--[[
    GlideLine v1.0.1
    GTA-V-style bike glide for GTA VI (build 1.0.2.1) running VISE 0.4.0+.

    Ride a bicycle or motorcycle, get airborne with speed on, hold the bike at
    the right pitch and it carries you. Too flat and it is just a fall. Too far
    back and it is just a fall the other way.

    F9      toggle GlideLine on/off
    Insert  VISE overlay: HUD, live tuning and this script's settings

]]

local PREFIX = "[glideline] "
local VERSION = "1.0.1"

local VC_MOTORCYCLE = 8
local VC_CYCLE = 13

-- Never let a glide fall faster than the game's own gravity would take you.
local GRAVITY = 9.8

-- ---------------------------------------------------------------------------
-- Settings (persisted through vise.storage)
-- ---------------------------------------------------------------------------
local cfg = {
    enabled = true,
    thrust = 3.0,          -- m/s^2 added along the direction you are travelling
    climb = 3.0,           -- m/s, best climb rate, reached only on the sweet spot
    sink = 0.6,            -- m/s, descent away from the sweet spot
    response = 0.55,       -- s, how gently vertical speed eases toward its target
    ramp = 0.8,            -- s, how long the glide takes to reach full strength
    align = 2.0,           -- 1/s, how fast horizontal travel follows the bike
    bleed = 1.0,           -- 1/s, how fast speed above cruise bleeds off
    cruise = 45.0,         -- m/s, speed above this bleeds off instead of building
    max_speed = 70.0,      -- m/s hard cap
    min_speed = 8.0,       -- m/s below which the angle does nothing at all
    full_speed = 24.0,     -- m/s at which the bike gives its full lift
    ideal_pitch = 30.0,    -- degrees nose-up at the sweet spot
    fly_window = 12.0,     -- degrees off the sweet spot that still climb
    glide_window = 28.0,   -- degrees off the sweet spot that still glide at all
    min_height = 1.2,      -- metres above ground needed to start a glide
    hold_time = 0.08,      -- s the pitch has to be right before a glide starts
    require_throttle = false,
    hud = true,
    debug = true,
    hotkey = "F9",
    gravity_off_value = false,
}

-- Settings live in VISE's per-script key/value store. If a build does not have
-- it, the mod runs on its defaults instead of failing to load.
local storage = if type(vise.storage) == "table" and type(vise.storage.get) == "function"
    then vise.storage
    else nil

local function load_number(key: string, fallback: number): number
    if storage == nil then
        return fallback
    end
    local ok, v = pcall(storage.get, key)
    return if ok and type(v) == "number" then v else fallback
end

local function load_bool(key: string, fallback: boolean): boolean
    if storage == nil then
        return fallback
    end
    local ok, v = pcall(storage.get, key)
    return if ok and type(v) == "boolean" then v else fallback
end

local function save(key: string, value: any)
    if storage ~= nil then
        pcall(storage.set, key, value)
    end
end

for key, fallback in pairs({
    thrust = cfg.thrust,
    climb = cfg.climb,
    sink = cfg.sink,
    response = cfg.response,
    ramp = cfg.ramp,
    align = cfg.align,
    bleed = cfg.bleed,
    cruise = cfg.cruise,
    max_speed = cfg.max_speed,
    min_speed = cfg.min_speed,
    ideal_pitch = cfg.ideal_pitch,
    fly_window = cfg.fly_window,
    glide_window = cfg.glide_window,
    full_speed = cfg.full_speed,
    min_height = cfg.min_height,
    hold_time = cfg.hold_time,
}) do
    cfg[key] = load_number("gl." .. key, fallback)
end
-- Always start armed. The on/off state used to be restored from storage, so one
-- F9 press in an earlier session left the mod doing nothing on every launch after
-- that, with no obvious sign of why.
cfg.enabled = true
save("gl.enabled", true)
cfg.require_throttle = load_bool("gl.require_throttle", cfg.require_throttle)
cfg.hud = load_bool("gl.hud", cfg.hud)
cfg.debug = load_bool("gl.debug", cfg.debug)

local best_glide: number = math.max(0.0, load_number("gl.best_time", 0.0))

-- ---------------------------------------------------------------------------
-- State (written on tick, read by the HUD/menu)
-- ---------------------------------------------------------------------------
local st = {
    active = false,
    veh = nil,
    grav_off = false,
    bike = false,
    lean = 0.0,
    pitch = 0.0,
    off = 0.0,
    support = 0.0,
    glide = 0.0,
    speed_factor = 0.0,
    speed = 0.0,
    alt = 0.0,
    vz = 0.0,
    strength = 0.0,
    glide_time = 0.0,
    total_glides = 0,
    status = "IDLE",
}

local beam = { speed = 0.0, lean = 0.0, alt = 0.0 }
local debug_accum = 0.0
local since_load = 0.0
local angle_hold = 0.0
local air_peak = -999.0
local was_air = false
local dbg = { air = false, wheels = true, vz = 0.0, target = 0.0, angle = 0.0, hs = 0.0 }

-- Checked once, the first time the native bridge answers, so an unsupported
-- game build announces itself in the log.
local natives_checked = false
local REQUIRED_NATIVES = {
    "PLAYER::PLAYER_PED_ID",
    "PED::GET_VEHICLE_PED_IS_USING",
    "ENTITY::IS_ENTITY_IN_AIR",
    "ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND",
    "ENTITY::GET_ENTITY_FORWARD_VECTOR",
    "ENTITY::GET_ENTITY_SPEED_VECTOR",
    "ENTITY::GET_ENTITY_SPEED",
    "VEHICLE::GET_VEHICLE_CLASS",
    "ENTITY::SET_ENTITY_VELOCITY",
    "VEHICLE::SET_VEHICLE_GRAVITY",
}

local function log(msg: string)
    vise.log(PREFIX .. msg)
end

-- Everything below goes through the runtime's optional surfaces, so each one is
-- checked rather than assumed: a build missing one should leave the mod running
-- with a line in the log, not stop the file from loading with no explanation.
local function runtime_label(): string
    local ok, info = pcall(vise.version)
    if ok and type(info) == "table" then
        return string.format("VISE %s (ABI %s.%s)",
            tostring(info.version), tostring(info.abi_major), tostring(info.abi_minor))
    end
    return "VISE version unknown"
end

local function platform_label(): string
    local ok, name = pcall(vise.platform)
    return if ok and type(name) == "string" then name else "unknown"
end

local function natives_ready(): boolean
    if type(vise.native) ~= "table" then
        return false
    end
    local ok, ready = pcall(vise.native.available)
    return ok and ready == true
end

local function handle_ok(handle: any): boolean
    if type(vise.native) ~= "table" or type(vise.native.handle_valid) ~= "function" then
        return false
    end
    local ok, valid = pcall(vise.native.handle_valid, handle)
    return ok and valid == true
end

local function nat(name: string, sig: string, ...: any): ...any
    if type(vise.native) ~= "table" then
        return false, "no native bridge"
    end
    return pcall(vise.native.call, name, sig, ...)
end

local function release(reason: string)
    if st.veh ~= nil and st.grav_off then
        if handle_ok(st.veh) then
            nat("VEHICLE::SET_VEHICLE_GRAVITY", "h,b->", st.veh, not cfg.gravity_off_value)
        end
        st.grav_off = false
    end
    if st.active then
        if st.glide_time > best_glide then
            best_glide = st.glide_time
            save("gl.best_time", math.floor(best_glide * 100.0) / 100.0)
        end
        log(string.format(
            "glide ended (%s): %.2fs, %.1f m/s, %.1f m alt",
            reason, st.glide_time, st.speed, st.alt
        ))
    end
    st.active = false
    st.strength = 0.0
    st.glide_time = 0.0
    angle_hold = 0.0
end

local function throttle_held(): boolean
    if type(vise.input) ~= "table" then
        return false
    end
    local ok_key, down = pcall(vise.input.is_down, "W")
    if ok_key and down == true then
        return true
    end
    if type(vise.input.pad_axis) == "function" then
        local ok_axis, value = pcall(vise.input.pad_axis, "RT")
        if ok_axis and type(value) == "number" and value > 0.15 then
            return true
        end
    end
    return false
end

-- Direction the bike is pointing, flattened to the ground plane. When the nose
-- is near vertical the forward vector has no usable horizontal part, so fall
-- back to the yaw of the bike.
local function travel_dir(veh: any, fx: number, fy: number): (number, number)
    local fh = math.sqrt(fx * fx + fy * fy)
    if fh > 0.08 then
        return fx / fh, fy / fh
    end
    local ok_rot, _, _, yaw = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", veh, 2)
    if ok_rot and type(yaw) == "number" then
        return -math.sin(yaw), math.cos(yaw)
    end
    return 0.0, 1.0
end

-- ---------------------------------------------------------------------------
-- Tick: read the bike, drive the glide
-- ---------------------------------------------------------------------------
vise.on_tick(function(dt: number)
    local safe_dt = if dt > 0.0 and dt < 0.25 then dt else 0.0

    -- Give the input layer half a second to settle before trusting the hotkey,
    -- so a key state read at load time cannot toggle the mod by itself.
    since_load += safe_dt
    local ok_hotkey, hotkey_pressed = pcall(function(): boolean
        return vise.input.just_pressed(cfg.hotkey) == true
    end)
    if since_load > 0.5 and ok_hotkey and hotkey_pressed then
        cfg.enabled = not cfg.enabled
        save("gl.enabled", cfg.enabled)
        if not cfg.enabled then
            release("disabled")
        end
        log(if cfg.enabled then "enabled" else "disabled")
    end

    if not natives_ready() then
        st.status = "NO NATIVES"
        return
    end

    -- Once the bridge is up, confirm the handful of natives the glide is built
    -- on. If a game update moves one of them, this is the line that says so
    -- instead of the mod silently doing nothing.
    if not natives_checked then
        natives_checked = true
        local missing = {}
        for _, required in ipairs(REQUIRED_NATIVES) do
            local ok_resolve, address = pcall(vise.native.resolve, required)
            if not ok_resolve or address == nil then
                table.insert(missing, required)
            end
        end
        if #missing > 0 then
            log("missing natives: " .. table.concat(missing, ", ") ..
                " - this game build may not be supported")
        else
            log(string.format("all %d required natives resolved", #REQUIRED_NATIVES))
        end
    end

    local ok_ped, ped = nat("PLAYER::PLAYER_PED_ID", "->h")
    if not ok_ped or not handle_ok(ped) then
        release("no ped")
        st.status = "NO PED"
        return
    end

    local ok_veh, veh = nat("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not ok_veh or not handle_ok(veh) then
        release("on foot")
        st.veh = nil
        st.bike = false
        st.status = "ON FOOT"
        return
    end

    if st.veh ~= veh then
        if st.active or st.grav_off then
            release("vehicle change")
        end
        st.veh = veh
        st.bike = false
        local ok_cls, cls = nat("VEHICLE::GET_VEHICLE_CLASS", "h->i32", veh)
        if ok_cls and (cls == VC_MOTORCYCLE or cls == VC_CYCLE) then
            st.bike = true
        else
            local ok_model, model = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
            if ok_model and type(model) == "string" then
                local ok_b1, b1 = nat("VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", model)
                local ok_b2, b2 = nat("VEHICLE::IS_THIS_MODEL_A_BICYCLE", "u64->b", model)
                st.bike = (ok_b1 and b1 == true) or (ok_b2 and b2 == true)
            end
        end
        log(string.format("vehicle changed: class %s, bike=%s",
            tostring(ok_cls and cls or "?"),
            tostring(st.bike)))
    end

    st.status = if st.bike then "BIKE" else "NOT A BIKE"

    if not st.bike then
        if st.active then
            release("not a bike")
        end
        return
    end

    local ok_air, in_air = nat("ENTITY::IS_ENTITY_IN_AIR", "h->b", veh)
    local ok_alt, alt = nat("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h->f32", veh)
    local ok_fwd, fx, fy, fz = nat("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", veh)
    local ok_spd, speed = nat("ENTITY::GET_ENTITY_SPEED", "h->f32", veh)
    local ok_vel, vx, vy, vz = nat("ENTITY::GET_ENTITY_SPEED_VECTOR", "h,b->v3", veh, false)
    local ok_onw, on_wheels = nat("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS", "h->b", veh)

    if not (ok_air and ok_alt and ok_fwd and ok_spd and ok_vel) then
        st.status = "NATIVE ERROR"
        release("native error")
        return
    end

    local lean = math.clamp(fz, -1.0, 1.0)
    local pitch = math.deg(math.asin(lean))
    local airborne = in_air == true

    -- Record how far back the bike actually gets while it is off the ground. This
    -- is what the sweet spot has to be tuned against; guessing it put the window
    -- somewhere the bike never reached.
    if airborne then
        if pitch > air_peak then
            air_peak = pitch
        end
    elseif was_air then
        log(string.format("airtime peaked at %.0f deg nose-up", air_peak))
        air_peak = -999.0
    end
    was_air = airborne

    st.lean = lean
    st.pitch = pitch
    st.speed = speed
    st.alt = alt
    st.vz = vz
    beam.speed, beam.lean, beam.alt = speed, lean, alt

    dbg.air = airborne
    dbg.wheels = ok_onw and on_wheels == true
    dbg.vz = vz

    -- How far the nose is from the sweet spot, in degrees. This is the whole
    -- difficulty of the trick: too flat gives no lift, and past the window you
    -- drop out of the glide and fall the way the game would otherwise drop you.
    local off = pitch - cfg.ideal_pitch
    local adist = math.abs(off)

    -- Two bands, because the trick has two halves. Inside the narrow one the
    -- bike is on its sweet spot and gives real lift. Outside it but still inside
    -- the wide one you are gliding rather than flying: you keep every bit of
    -- momentum and sink slowly. Past the wide band the mod lets go and the game
    -- drops you the way it normally would. Being a few degrees off should never
    -- feel like the mod switched itself off.
    local fly_d = math.clamp(adist / cfg.fly_window, 0.0, 1.0)
    local lift = 1.0 - fly_d * fly_d
    local glide_d = math.clamp(adist / cfg.glide_window, 0.0, 1.0)
    local glide = 1.0 - glide_d * glide_d

    local in_window = adist <= cfg.glide_window
    local hold_window = adist <= cfg.glide_window * 1.02

    st.off = off
    st.support = lift
    st.glide = glide
    dbg.target = off

    if not cfg.enabled then
        st.status = "DISABLED - " .. cfg.hotkey
        if st.active then
            release("disabled")
        end
        return
    end

    if airborne and in_window then
        angle_hold += safe_dt
    else
        angle_hold = 0.0
    end

    local want = airborne
        and speed > cfg.min_speed
        and in_window
        and alt > cfg.min_height
        and angle_hold >= cfg.hold_time

    if want and cfg.require_throttle and not throttle_held() then
        want = false
    end

    if not st.active then
        if not want then
            st.status = if airborne then "AIRBORNE" else "GROUND"
            return
        end

        st.active = true
        st.strength = 0.0
        st.glide_time = 0.0
        if not st.grav_off then
            st.grav_off = nat("VEHICLE::SET_VEHICLE_GRAVITY", "h,b->", veh, cfg.gravity_off_value)
        end
        st.total_glides += 1
        log(string.format(
            "glide started: %.0f deg (off %+.0f), %.1f m/s, alt %.1f, vz %.1f",
            pitch, off, speed, alt, vz
        ))
    end

    local still_ok = cfg.enabled
        and airborne
        and speed > cfg.min_speed * 0.75
        and hold_window
        and alt > 0.4

    if not still_ok then
        local why = "too slow"
        if not airborne then
            why = "landed"
        elseif not hold_window then
            why = if off > 0.0 then "over-rotated" else "nose down"
        end
        release(why)
        st.status = "GROUND"
        return
    end

    st.glide_time += safe_dt

    -- The glide eases in rather than snapping on: strength ramps 0 -> 1 over
    -- cfg.ramp seconds, so the acceleration builds the way the original does.
    st.strength = math.clamp(st.strength + (if cfg.ramp > 0.01 then safe_dt / cfg.ramp else 1.0), 0.0, 1.0)
    local strength = st.strength

    local dirx, diry = travel_dir(veh, fx, fy)

    -- Keep every bit of horizontal momentum and travel the way you are already
    -- going. The bike's facing only nudges that direction, and only while it
    -- still agrees with your travel: a nose pitched past vertical flips the
    -- flattened forward vector, and following it turned glides into a slow
    -- reverse towards the bike's nose.
    local hs = math.sqrt(vx * vx + vy * vy)
    local ux, uy = dirx, diry
    if hs > 0.05 then
        ux, uy = vx / hs, vy / hs
    end

    local mx, my = ux, uy
    local agree = dirx * ux + diry * uy
    if agree > 0.15 then
        local align = math.clamp(cfg.align * safe_dt * strength, 0.0, 1.0)
        mx = ux + (dirx - ux) * align
        my = uy + (diry - uy) * align
        local ml = math.sqrt(mx * mx + my * my)
        if ml > 1e-4 then
            mx, my = mx / ml, my / ml
        end
    end

    -- Speed only ever builds along the way you are already travelling, so the
    -- thrust can slow a glide but can never turn it around.
    local nhs = hs + cfg.thrust * strength * safe_dt
    if nhs > cfg.cruise then
        nhs = nhs - (nhs - cfg.cruise) * math.clamp(cfg.bleed * safe_dt, 0.0, 1.0)
    end
    nhs = math.min(nhs, cfg.max_speed)

    local nx, ny = mx * nhs, my * nhs

    -- Speed is the other half of the trick. The same angle at half speed barely
    -- carries you; only a genuinely fast bike climbs. The exponent keeps mid
    -- speeds useful instead of making everything under full speed feel dead.
    local speed_span = math.max(cfg.full_speed - cfg.min_speed, 0.001)
    local speed_factor = math.clamp((hs - cfg.min_speed) / speed_span, 0.0, 1.0) ^ 0.7
    local target_vz = cfg.climb * lift * speed_factor - cfg.sink * (1.0 - glide)

    local ease = if cfg.response > 0.01 then math.clamp(safe_dt / cfg.response, 0.0, 1.0) else 1.0
    local desired = vz + (target_vz - vz) * ease * strength

    -- This is the important guard. The vehicle's own gravity is off while the
    -- glide runs, so anything that pulls you down is this script. Never let it
    -- pull harder than the game's gravity would, or a glide that is merely
    -- imperfect ends up falling faster than if the mod were not installed.
    local floor = vz - GRAVITY * safe_dt
    if desired < floor then
        desired = floor
    end

    local nz = desired
    if nz > cfg.climb * 1.25 then
        nz = cfg.climb * 1.25
    end

    dbg.vz = nz
    dbg.hs = nhs
    dbg.angle = if nhs > 0.01 then math.deg(math.atan(nz / nhs)) else 90.0

    st.speed_factor = speed_factor
    st.vz = nz

    if not nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", veh, nx, ny, nz) then
        release("velocity rejected")
        return
    end

    st.status = "GLIDING"

    if cfg.debug then
        debug_accum += safe_dt
        if debug_accum >= 0.25 then
            debug_accum = 0.0
            log(string.format(
                "state pitch=%.0fdeg off=%+.0fdeg lift=%.2f glide=%.2f spd=%.2f |v|=%.1f vz=%.2f->%.2f top=%.0fdeg strength=%.2f grav=%s",
                pitch, off, lift, glide, speed_factor, math.sqrt(nx * nx + ny * ny + nz * nz),
                nz, target_vz, dbg.angle, strength, tostring(st.grav_off)
            ))
        end
    end
end)

vise.on_unload(function(reason)
    if st.veh ~= nil and st.grav_off and handle_ok(st.veh) then
        nat("VEHICLE::SET_VEHICLE_GRAVITY", "h,b->", st.veh, not cfg.gravity_off_value)
    end
    st.grav_off = false
    st.active = false
    st.strength = 0.0
    st.veh = nil
    log("unloaded (" .. tostring(reason) .. ")")
end)

-- ---------------------------------------------------------------------------
-- HUD
-- ---------------------------------------------------------------------------
-- The overlay's own font is small, so the HUD loads its own if the ttf that
-- ships with the mod is sitting next to it. Missing font is not an error: the
-- HUD just falls back to the overlay font.
local have_fonts = false
local font_title: number? = nil
local font_status: number? = nil
local font_detail: number? = nil

local function ensure_fonts()
    if have_fonts then
        return
    end
    have_fonts = true
    if type(vise.ui.load_font) ~= "function" then
        log("hud font API unavailable; the HUD uses the overlay font")
        return
    end
    local ok1, id1 = pcall(vise.ui.load_font, "fonts/Rajdhani-SemiBold.ttf", 24)
    if ok1 and type(id1) == "number" then
        font_title = id1
    end
    local ok2, id2 = pcall(vise.ui.load_font, "fonts/Rajdhani-SemiBold.ttf", 19)
    if ok2 and type(id2) == "number" then
        font_status = id2
    end
    local ok3, id3 = pcall(vise.ui.load_font, "fonts/Rajdhani-SemiBold.ttf", 16)
    if ok3 and type(id3) == "number" then
        font_detail = id3
    end
    if font_title ~= nil or font_status ~= nil or font_detail ~= nil then
        log("hud font loaded from scripts/fonts/Rajdhani-SemiBold.ttf")
    else
        log("hud font not found, HUD falls back to the overlay font (small)")
    end
end

local function text_width(text: string, font_id: number?): number
    local ok, w = pcall(vise.ui.measure_text, text, font_id)
    if ok and type(w) == "number" and w > 0.0 then
        return w
    end
    return #text * 9.0
end

local function draw_hud()
    if not cfg.hud then
        return
    end
    if not st.active and not st.bike then
        return
    end

    ensure_fonts()

    local title = "GLIDELINE"
    local status = st.status
    local timer = if st.active and st.glide_time > 0.05
        then string.format("%.1fs  %.0f km/h", st.glide_time, beam.speed * 3.6)
        else ""
    local detail = string.format("pitch %.0f  off %+.0f  lift %.0f  glide %.0f",
        st.pitch, st.off, st.support * 100.0, st.glide * 100.0)

    local pad = 14.0
    local inner = math.max(
        text_width(title, font_title),
        text_width(status, font_status) + text_width(timer, font_status) + 18.0,
        text_width(detail, font_detail)
    )
    local w = math.clamp(inner + pad * 2.0 + 6.0, 240.0, 460.0)
    local h = 92.0

    local ok_vw, vw = pcall(vise.ui.viewport_size)
    if not ok_vw or type(vw) ~= "number" then
        vw = 0.0
    end
    local x = if vw > 0 then vw - w - 24.0 else 400.0
    local y = 24.0

    local accent = if st.active then { 0.36, 0.92, 0.78 } else { 0.55, 0.6, 0.68 }
    vise.ui.draw_rect(x, y, w, h, 0.06, 0.07, 0.10, 0.84, 7.0)
    vise.ui.draw_rect(x, y, 4.0, h, accent[1], accent[2], accent[3], 0.95, 2.0)

    vise.ui.draw_text(x + pad, y + 6.0, title, accent[1], accent[2], accent[3], 1.0, font_title)
    vise.ui.draw_text(x + pad, y + 36.0, status, 0.94, 0.96, 1.0, 1.0, font_status)

    if timer ~= "" then
        local tw = text_width(timer, font_status)
        vise.ui.draw_text(x + w - pad - tw, y + 36.0, timer, 0.82, 0.88, 0.96, 1.0, font_status)
    end

    vise.ui.draw_text(x + pad, y + 66.0, detail, 0.74, 0.80, 0.90, 1.0, font_detail)
end



-- ---------------------------------------------------------------------------
-- Overlay menu
-- ---------------------------------------------------------------------------
local function draw_menu()
    vise.ui.window("GlideLine " .. VERSION, function()
        vise.ui.text(string.format("Status: %s   glides: %d   best: %.2fs",
            st.status, st.total_glides, best_glide))

        local next_enabled, changed = vise.ui.checkbox("Enabled (" .. cfg.hotkey .. ")", cfg.enabled)
        if changed then
            cfg.enabled = next_enabled
            save("gl.enabled", cfg.enabled)
            if not cfg.enabled then
                release("disabled")
            end
        end

        local next_hud, hud_changed = vise.ui.checkbox("Show HUD", cfg.hud)
        if hud_changed then
            cfg.hud = next_hud
            save("gl.hud", cfg.hud)
        end

        local next_dbg, dbg_changed = vise.ui.checkbox("Log state to vise.log", cfg.debug)
        if dbg_changed then
            cfg.debug = next_dbg
            save("gl.debug", cfg.debug)
        end

        local next_thr, thr_changed = vise.ui.checkbox("Require throttle (W / RT)", cfg.require_throttle)
        if thr_changed then
            cfg.require_throttle = next_thr
            save("gl.require_throttle", cfg.require_throttle)
        end

        vise.ui.separator()

        local next_ideal, ideal_changed = vise.ui.slider_float("Perfect pitch (deg)", cfg.ideal_pitch, 10.0, 75.0)
        if ideal_changed then
            cfg.ideal_pitch = next_ideal
            save("gl.ideal_pitch", cfg.ideal_pitch)
        end

        local next_fly, fly_changed = vise.ui.slider_float("Fly window (deg)", cfg.fly_window, 2.0, 30.0)
        if fly_changed then
            cfg.fly_window = next_fly
            save("gl.fly_window", cfg.fly_window)
        end

        local next_gw, gw_changed = vise.ui.slider_float("Glide window (deg)", cfg.glide_window, 5.0, 60.0)
        if gw_changed then
            cfg.glide_window = next_gw
            save("gl.glide_window", cfg.glide_window)
        end

        local next_full, full_changed = vise.ui.slider_float("Full lift at (m/s)", cfg.full_speed, 5.0, 60.0)
        if full_changed then
            cfg.full_speed = next_full
            save("gl.full_speed", cfg.full_speed)
        end

        local next_climb, climb_changed = vise.ui.slider_float("Max climb (m/s)", cfg.climb, 0.0, 6.0)
        if climb_changed then
            cfg.climb = next_climb
            save("gl.climb", cfg.climb)
        end

        local next_sink, sink_changed = vise.ui.slider_float("Sink (m/s)", cfg.sink, 0.0, 5.0)
        if sink_changed then
            cfg.sink = next_sink
            save("gl.sink", cfg.sink)
        end

        local next_thrust, thrust_changed = vise.ui.slider_float("Thrust", cfg.thrust, 0.0, 20.0)
        if thrust_changed then
            cfg.thrust = next_thrust
            save("gl.thrust", cfg.thrust)
        end

        local next_resp, resp_changed = vise.ui.slider_float("Response (s)", cfg.response, 0.1, 1.5)
        if resp_changed then
            cfg.response = next_resp
            save("gl.response", cfg.response)
        end

        local next_ramp, ramp_changed = vise.ui.slider_float("Ramp-up (s)", cfg.ramp, 0.0, 2.5)
        if ramp_changed then
            cfg.ramp = next_ramp
            save("gl.ramp", cfg.ramp)
        end

        local next_cruise, cruise_changed = vise.ui.slider_float("Cruise speed (m/s)", cfg.cruise, 10.0, 90.0)
        if cruise_changed then
            cfg.cruise = next_cruise
            save("gl.cruise", cfg.cruise)
        end

        local next_max, max_changed = vise.ui.slider_float("Max speed (m/s)", cfg.max_speed, 10.0, 120.0)
        if max_changed then
            cfg.max_speed = next_max
            save("gl.max_speed", cfg.max_speed)
        end

        local next_mins, mins_changed = vise.ui.slider_float("Min speed (m/s)", cfg.min_speed, 1.0, 30.0)
        if mins_changed then
            cfg.min_speed = next_mins
            save("gl.min_speed", cfg.min_speed)
        end

        vise.ui.separator()
        vise.ui.text(string.format("pitch %.0f deg  off %+.0f  lift %.0f%%  glide %.0f%%",
            st.pitch, st.off, st.support * 100.0, st.glide * 100.0))
        vise.ui.text(string.format("speed %.0f km/h  lift factor %.0f%%", st.speed * 3.6, st.speed_factor * 100.0))
        vise.ui.text(string.format("peak this airtime %.0f deg   glide band %.0f to %.0f",
            air_peak, cfg.ideal_pitch - cfg.glide_window, cfg.ideal_pitch + cfg.glide_window))
        vise.ui.text(string.format("air=%s wheels=%s  vz %.2f  target %+.2f  strength %.2f",
            tostring(dbg.air), tostring(dbg.wheels), dbg.vz, dbg.target, st.strength))
    end, { x = 64.0, y = 40.0, w = 400.0, h = 640.0 })
end

-- ---------------------------------------------------------------------------
-- Attach the UI
-- ---------------------------------------------------------------------------
-- The HUD and the settings window are drawn by VISE's overlay. A build without
-- that bridge, or a vise.ini with enable_overlay = false, should still glide,
-- so this warns in the log instead of failing.
local function ui_has(name: string): boolean
    if type(vise.ui) ~= "table" then
        return false
    end
    return type(vise.ui[name]) == "function"
end

local hud_registered = false
local menu_registered = false

if ui_has("on_hud") then
    hud_registered = pcall(vise.ui.on_hud, draw_hud) == true
    if not hud_registered then
        log("HUD registration was rejected; no on-screen readout this session")
    end
else
    log("no HUD bridge in this VISE build; the readout is unavailable")
end

if ui_has("on_menu") then
    menu_registered = pcall(vise.ui.on_menu, draw_menu) == true
    if not menu_registered then
        log("menu registration was rejected; the settings window is unavailable")
    end
else
    log("no menu bridge in this VISE build; the settings window is unavailable")
end

log(string.format(
    "loaded v%s on %s, platform %s (natives=%s, storage=%s, hud=%s, menu=%s, armed=%s)",
    VERSION,
    runtime_label(),
    platform_label(),
    tostring(natives_ready()),
    tostring(storage ~= nil),
    tostring(hud_registered),
    tostring(menu_registered),
    tostring(cfg.enabled)
))
