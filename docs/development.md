# Development guide

Everything needed to understand, change and ship GlideLine without prior context.
If you only want to use the mod, start with the [README](../README.md) and
[install guide](install.md); this file is for working on the code.

## Repository map

| Path | What it is |
| --- | --- |
| `scripts/glideline.luau` | The whole mod. One Luau file, no runtime dependencies, no builds. |
| `scripts/fonts/Rajdhani-SemiBold.ttf` | HUD font (loaded at 24 / 19 / 16 px). Also the font used in the banner and icon. |
| `scripts/fonts/OFL.txt` | Rajdhani's SIL OFL 1.1 licence. Must stay next to the font. |
| `assets/banner.png` | 1280x720 banner for GitHub and PortWatch. |
| `assets/icon.png` | 256x256 icon for GitHub and PortWatch. |
| `docs/install.md` | Installing VISE and the mod (automatic and manual), checking the log, toggling, updating, uninstalling and troubleshooting. |
| `docs/tuning.md` | Every setting, the model equations, practical tuning advice. |
| `docs/development.md` | This file. |
| `docs/portwatch.md` | Prepared PortWatch submission text. **Not submitted yet.** |
| `Install-GlideLine.cmd` | One-click Windows installer wrapper: finds the runner, installs a minimal VISE, copies GlideLine and its font. |
| `tools/Install-GlideLine.ps1` | PowerShell implementation of the installer; can also be run directly with options (trims optional VISE extras by default). |
| `CHANGELOG.md` | Human-readable history, newest first. |
| `.github/ISSUE_TEMPLATE/bug_report.md` | Bug report template asking for build/runner/VISE/GlideLine versions and `[glideline]` log lines. |

Things the mod creates at runtime and that are never committed (`.gitignore`):

- `<runner folder>/scripts/.data/glideline.json` - saved settings, written by VISE's
  per-script key/value storage. Delete it to reset everything.
- `<runner folder>/vise.log` - VISE's log, including every `[glideline]` line.

## How VISE runs the mod

GlideLine is a VISE Luau mod for GTA VI build **1.0.2.1**, VISE **0.4.0+** (ABI 1.1).

A runner folder with VISE installed looks like:

    <runner folder>/
      vodka.exe                 (or victory.exe, larp.exe, foxhound.exe, ...)
      xinput1_4.dll             VISE proxy, loaded by the runner at start
      vise_core.dll             VISE core, injected into the game process
      vise.ini                  runtime config
      plugins/
        vise-luau.asi           Luau script host
        vise-menu.asi
        vise-mnk.asi
        vise-vfs.asi
      profiles/
        natives.1.0.2.1.json    verified native hashes for the build
      scripts/
        glideline.luau          <- GlideLine
        fonts/Rajdhani-SemiBold.ttf
        .data/glideline.json    <- saved settings (created at runtime)

Relevant facts:

- **Script loading.** Every `*.luau` directly in `scripts/` is loaded and run.
  `scripts/lib/` is only for `require()` modules - do not put the mod there.
  Fonts passed to `vise.ui.load_font` are resolved relative to `scripts/`.
- **Hot reload.** With `enable_luau_watch = true` (default) saving
  `scripts/glideline.luau` reloads it about 250 ms later. Locals reset on reload;
  stored settings survive. To test a change in game, copy the edited file over
  `<runner folder>/scripts/glideline.luau` - no restart needed.
- **Tick rate.** `tick_hz = 60` is configured, but the observed real rate on the
  vodka runner is about 24 Hz (pitch is sampled roughly every 42 ms). **All
  physics must be `dt`-based** and must not assume 60 Hz.
- **Overlay.** `[vise] enable_overlay = true` in `vise.ini` is required for the
  HUD and settings window to draw at all. With it off the mod works normally and
  nothing looks wrong - the HUD is just invisible. **Insert** toggles the overlay.
- **Natives only inside `on_tick` / `on_unload`.** Never call a native from init
  or from a UI callback.
- **Storage.** `vise.storage.get/set` is a JSON key/value store per script.
- **Optional APIs.** Every surface the script uses (`vise.native`, `vise.storage`,
  `vise.ui.load_font`, `measure_text`, `on_hud`, `on_menu`, `vise.input.pad_axis`,
  `vise.platform`, `vise.version`) is checked with `type(...)` / `pcall` and has a
  fallback or a log line. An unguarded optional call kills the whole file at load
  and looks like a dead mod, so keep new calls guarded the same way.

### VISE APIs used

`vise.on_tick(fn(dt))`, `vise.on_unload(fn(reason))`, `vise.log(msg)`,
`vise.version()`, `vise.platform()`, `vise.native.available()`,
`vise.native.handle_valid(h)`, `vise.native.call(name, sig, ...)`,
`vise.storage.get/set`, `vise.input.is_down(key)`, `vise.input.just_pressed(key)`,
`vise.input.pad_axis("RT")`, `vise.ui.on_hud(fn)`, `vise.ui.on_menu(fn)`,
`vise.ui.window/text/checkbox/slider_float/separator/draw_rect/draw_text`,
`vise.ui.load_font`, `vise.ui.measure_text`, `vise.ui.push_font/pop_font`,
`vise.ui.viewport_size`.

ABI 1.1 signature tokens: `h` entity handle (validate with
`vise.native.handle_valid` before reuse - handles go stale), `b` bool, `i32`,
`f32`, `u64` (arrives as a `"0x..."` string), `v3` (3 separate numbers in, 3
separate numbers out), `->` separates args from return values.

## The script, top to bottom

### Settings (`cfg`) and persistence

All defaults live in one `cfg` table at the top of the file. Numeric settings are
persisted under `gl.<field>` and loaded on start (e.g. `gl.thrust`,
`gl.ideal_pitch`, `gl.best_time`). Booleans persisted: `gl.require_throttle`,
`gl.hud`, `gl.debug`. `hotkey` is not persisted.

**`enabled` is never restored from storage.** It always starts `true` and is
written back as `true` (see lesson 4 below).

| Key | Default | Meaning |
| --- | --- | --- |
| `thrust` | 3.0 | m/s^2 along current travel direction |
| `climb` | 3.0 | m/s best climb rate, only on the sweet spot at full speed |
| `sink` | 0.6 | m/s descent at the edge of the glide window |
| `response` | 0.55 | s, easing time constant for vertical speed |
| `ramp` | 0.8 | s, glide strength ramps 0 -> 1 |
| `align` | 2.0 | 1/s, how fast horizontal travel turns toward the bike heading |
| `bleed` | 1.0 | 1/s, bleed above `cruise` |
| `cruise` | 45.0 | m/s, speed above which bleed applies |
| `max_speed` | 70.0 | m/s hard cap |
| `min_speed` | 8.0 | m/s (~29 km/h) below which the angle does nothing |
| `full_speed` | 24.0 | m/s (~85 km/h) where lift reaches 100% |
| `ideal_pitch` | 30.0 | degrees nose-up at the sweet spot |
| `fly_window` | 12.0 | degrees off sweet spot that still climb |
| `glide_window` | 28.0 | degrees off sweet spot that still glide at all |
| `min_height` | 1.2 | m above ground needed to start |
| `hold_time` | 0.08 | s the pitch must stay in band before engaging |
| `require_throttle` | false | require W or RT while gliding |
| `hud` | true | draw the HUD |
| `debug` | true | 4 Hz state line to `vise.log` |
| `hotkey` | "F9" | session toggle |
| `gravity_off_value` | false | value sent to `SET_VEHICLE_GRAVITY` while gliding |

`gravity_off_value` exists as a polarity switch in case a port ever treats
`SET_VEHICLE_GRAVITY` backwards. On build 1.0.2.1 `true` = gravity on, `false` =
zero-G; the release code restores gravity with `not cfg.gravity_off_value`.

### State

`st` is written on tick and read by the HUD and menu: `active`, `veh`, `grav_off`,
`bike`, `lean`, `pitch`, `off`, `support` (lift), `glide`, `speed_factor`, `speed`,
`alt`, `vz`, `strength`, `glide_time`, `total_glides`, `status`.

Locals: `beam` (snapshot for the HUD), `debug_accum`, `since_load`, `angle_hold`,
`air_peak`, `was_air`, `dbg` (air/wheels/vz/target/angle/hs for the menu),
`natives_checked`, `REQUIRED_NATIVES`.

Status strings shown on the HUD: `IDLE`, `DISABLED - F9`, `BIKE`, `NOT A BIKE`,
`ON FOOT`, `NO PED`, `NO NATIVES`, `NATIVE ERROR`, `AIRBORNE`, `GROUND`, `GLIDING`.

### Per-tick flow (`vise.on_tick`)

1. `safe_dt = dt` if `0 < dt < 0.25`, else `0` (guards against hitches).
2. `since_load += dt`. The hotkey (`F9`) is ignored for the first 0.5 s after load
   (stray keypresses at startup). Toggling flips `cfg.enabled`.
3. One-shot check (first tick the native bridge answers): every name in
   `REQUIRED_NATIVES` is resolved; logs `all 10 required natives resolved` or
   `missing natives: <names>`. Missing ones leave the mod loaded but inert.
4. `PLAYER::PLAYER_PED_ID` -> ped; `PED::GET_VEHICLE_PED_IS_USING(ped, false)` ->
   vehicle. No ped => `NO PED`; no vehicle => `ON FOOT`.
5. On vehicle change: release any glide, then detect bike: `GET_VEHICLE_CLASS` is
   8 (`VC_MOTORCYCLE`) or 13 (`VC_CYCLE`), otherwise fall back to
   `IS_THIS_MODEL_A_BIKE` / `IS_THIS_MODEL_A_BICYCLE` on the model hash (catches
   custom models that report another class). Logs
   `vehicle changed: class X, bike=Y`.
6. Read `IS_ENTITY_IN_AIR`, `GET_ENTITY_HEIGHT_ABOVE_GROUND`,
   `GET_ENTITY_FORWARD_VECTOR` (fx, fy, fz), `GET_ENTITY_SPEED` (scalar),
   `GET_ENTITY_SPEED_VECTOR(veh, false)` (world velocity vx, vy, vz),
   `IS_VEHICLE_ON_ALL_WHEELS`. Any failure -> `NATIVE ERROR` and release.
7. `pitch = deg(asin(clamp(fz, -1, 1)))`. While airborne, track the maximum pitch
   (`air_peak`); on touchdown log `airtime peaked at NN deg nose-up` and reset.
   This is how the sweet spot was chosen - use it when tuning for a new bike/port.
8. Angle support:
   ```
   off        = pitch - ideal_pitch          (degrees, signed)
   adist      = abs(off)
   lift       = 1 - clamp(adist / fly_window,   0, 1)^2
   glide      = 1 - clamp(adist / glide_window, 0, 1)^2
   in_window  = adist <= glide_window
   hold_window= adist <= glide_window * 1.02  (release hysteresis)
   ```
9. If disabled: release if active, status `DISABLED - F9`, return.
10. `angle_hold` accumulates `safe_dt` while airborne and `in_window`, else resets.
11. **Engage** (`want`): airborne AND `speed > min_speed` AND `in_window` AND
    `alt > min_height` AND `angle_hold >= hold_time` (and throttle held, if
    `require_throttle`). On engage: `active = true`, `strength = 0`,
    `glide_time = 0`, `SET_VEHICLE_GRAVITY(veh, gravity_off_value)` (stores the
    call result in `grav_off`), `total_glides++`, and logs
    `glide started: NN deg (off +N), V m/s, alt A, vz Z`.
12. **Hold** (`still_ok`): still enabled AND airborne AND
    `speed > min_speed * 0.75` AND `hold_window` AND `alt > 0.4`. If not, release
    with a reason (`landed`, `over-rotated` when `off > 0`, `nose down`, `too
    slow`) and return.
13. `glide_time += safe_dt`; `strength = clamp(strength + dt / ramp, 0, 1)` (or 1
    when `ramp <= 0.01`).
14. Horizontal velocity (units m/s):
    - `hs = sqrt(vx^2 + vy^2)`; unit travel direction `u` = velocity direction if
      `hs > 0.05`, else the flattened forward direction.
    - Bike heading `dir = travel_dir(veh, fx, fy)`: flattened forward vector if
      its horizontal length is `> 0.08`, otherwise `(-sin(yaw), cos(yaw))` from
      `GET_ENTITY_ROTATION(veh, 2)` (yaw = third return value).
    - Turn direction toward `dir` **only if** `dot(dir, u) > 0.15`, at rate
      `align * dt * strength`, then renormalise.
    - `nhs = hs + thrust * strength * dt`.
    - If `nhs > cruise`: `nhs -= (nhs - cruise) * clamp(bleed * dt, 0, 1)`.
    - `nhs = min(nhs, max_speed)`; `nx, ny = m.x * nhs, m.y * nhs`.
    - Momentum is never rebuilt from the forward vector (lesson 1 and 3).
15. Vertical velocity:
    ```
    speed_factor = clamp((hs - min_speed) / max(full_speed - min_speed, 0.001), 0, 1)^0.7
    target_vz    = climb * lift * speed_factor - sink * (1 - glide)
    ease         = clamp(dt / response, 0, 1)   (1 if response <= 0.01)
    desired      = vz + (target_vz - vz) * ease * strength
    floor        = vz - 9.8 * dt                (never fall faster than gravity)
    if desired < floor then desired = floor end
    nz           = min(desired, climb * 1.25)
    ```
16. `SET_ENTITY_VELOCITY(veh, nx, ny, nz)`. If the call fails -> release
    (`velocity rejected`). Otherwise status `GLIDING`.
17. Debug line (every 0.25 s while `cfg.debug`):
    `state pitch=NNdeg off=+Ndeg lift=X.XX glide=X.XX spd=X.XX |v|=N.N
    vz=A->B top=Ndeg strength=X.XX grav=bool`.
    `vz=A->B` is **current vz -> target_vz**; `top` is the trajectory angle
    `deg(atan(nz / nhs))`; `grav` is only whether the `SET_VEHICLE_GRAVITY` call
    succeeded.

`release(reason)` is the single exit path: it restores gravity with
`SET_VEHICLE_GRAVITY(veh, not gravity_off_value)` if `grav_off` is set and the
handle is still valid, updates `best_glide` / `gl.best_time` (2 dp), logs
`glide ended (<reason>): T.TTs, V m/s, A m alt`, and clears `active`, `strength`,
`glide_time`, `angle_hold`.

`vise.on_unload(reason)` also restores gravity, resets state and logs
`unloaded (<reason>)`.

### Natives used

All calls go through `nat(name, sig, ...)`, which checks `vise.native` and wraps
`vise.native.call` in `pcall`. Hashes are the verified 1.0.2.1 entries in VISE's
profile; the script calls natives by name, VISE resolves the hash.

| Native | Hash | Signature | Notes |
| --- | --- | --- | --- |
| `PLAYER::PLAYER_PED_ID` | - | `->h` | |
| `PED::GET_VEHICLE_PED_IS_USING` | 0xE5D157829F6B52FE | `h,b->h` | 2nd arg `false` |
| `VEHICLE::GET_VEHICLE_CLASS` | 0xB9A1D69F41F0839E | `h->i32` | 8 = motorcycle, 13 = cycle |
| `ENTITY::GET_ENTITY_MODEL` | - | `h->u64` | hashes come back as `"0x..."` strings |
| `VEHICLE::IS_THIS_MODEL_A_BIKE` | 0xDEDA33888CCE42E0 | `u64->b` | fallback bike test |
| `VEHICLE::IS_THIS_MODEL_A_BICYCLE` | 0xD7CA5AE9D45F5198 | `u64->b` | fallback bike test |
| `ENTITY::IS_ENTITY_IN_AIR` | 0xB68DFF497791C813 | `h->b` | engage/release gate |
| `ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND` | 0x5F709C16F2C4A451 | `h->f32` | |
| `ENTITY::GET_ENTITY_FORWARD_VECTOR` | 0xA44F6468DBED263F | `h->v3` | fz = sin(pitch) |
| `ENTITY::GET_ENTITY_SPEED` | 0x5ACC207E04945AEF | `h->f32` | scalar speed, gate |
| `ENTITY::GET_ENTITY_SPEED_VECTOR` | 0x95BE623A0D24F67E | `h,b->v3` | 2nd arg `false` = world space |
| `ENTITY::GET_ENTITY_ROTATION` | 0x3CD34B701F635079 | `h,i32->v3` | order 2; 3rd value = yaw in radians |
| `VEHICLE::IS_VEHICLE_ON_ALL_WHEELS` | - | `h->b` | menu readout only |
| `VEHICLE::SET_VEHICLE_GRAVITY` | 0x588ADBCC60B33179 | `h,b->` | `true` = normal gravity, `false` = zero-G |
| `ENTITY::SET_ENTITY_VELOCITY` | 0x91692E90E3664484 | `h,v3->` | `v3` = 3 separate numbers |

Do not add `ENTITY::APPLY_FORCE_TO_ENTITY`: in the 1.0.2.1 profile it is flagged
with `skipped_internal_slot` and is unverified. Prefer natives marked active.

### HUD

`vise.ui.on_hud(draw_hud)` draws top-right only while `cfg.hud` and the player is
on a bike or gliding. Fonts are loaded once with `vise.ui.load_font` from
`scripts/fonts/Rajdhani-SemiBold.ttf` at 24 px (title), 19 px (status and timer),
16 px (detail); on failure it logs and falls back to the overlay font (small).
Text width comes from `vise.ui.measure_text` (fallback `#text * 9`). Box width is
`clamp(inner + 2*pad + 6, 240, 460)`, height 92, 24 px from the top-right edge,
4 px accent bar (teal `0.36, 0.92, 0.78` when gliding, grey otherwise). Contents:
`GLIDELINE` / status + timer `T.Ts  NN km/h` / `pitch NN  off +N  lift NN  glide
NN`.

### Settings window

`vise.ui.on_menu(draw_menu)`, window "GlideLine <VERSION>" at 64,40 400x640:
status/glides/best text; checkboxes Enabled (calls `release("disabled")`),
Show HUD, Log state to vise.log, Require throttle (W / RT); sliders for every
numeric cfg value (ranges in the file); live readout lines including
`peak this airtime NN deg` and the glide band `ideal-glide_window` to
`ideal+glide_window`.

## Why the code is the way it is (lessons from iteration)

These are real bugs that shipped in early versions and were fixed by user
testing. Read them before changing the physics.

1. **Do not rebuild horizontal velocity from the forward vector.** v0.1.0 did;
   at high lean the horizontal part of forward collapses toward zero, so the bike
   stopped or got pushed backwards. Horizontal direction now comes from current
   velocity; forward only nudges it when it roughly agrees with travel.
2. **Do not apply drag to all axes.** v0.2.0 applied 0.22/s drag everywhere while
   thrust pointed near-vertical; horizontal speed bled to zero and the bike went
   straight up. There is no general drag. Speed only bleeds above `cruise`
   (45 m/s), and climb is capped at `climb * 1.25`.
3. **Past 90 deg pitch the flattened forward vector flips sign.** v0.4.1 aligned
   velocity to it, decelerating through zero and reversing the bike (it flew
   toward the rider's head). Fix: `agree = dot(dir, u) > 0.15` guard on
   alignment, and `travel_dir` falls back to yaw when horizontal forward < 0.08.
4. **Never persist the enabled toggle.** A stray F9 press once saved
   `enabled=false`, and every later launch silently did nothing ("it doesn't work
   at all"). Always start armed, save `gl.enabled = true`, ignore the hotkey for
   0.5 s after load, and show `DISABLED - F9` on the HUD when off.
5. **Angle difficulty was tuned from measurement, not guessed.** A guessed 37 deg
   sweet spot never engaged because the bike did not reach it. The log showed a
   bike settling at 26-36 deg while holding a glide (peak 86 deg at full
   pull-back), which is where `ideal_pitch = 30` comes from. The `air_peak` log
   line and HUD pitch readout exist for this.
6. **Two bands, not one.** A single tight window made the trick nearly
   impossible ("straight down like a rock") and an always-on lift made it too
   easy. Final model: a narrow fly band (perfect +- `fly_window`) with quadratic
   falloff for climb, and a wide glide band (perfect +- `glide_window`) where
   momentum is kept and the bike sinks gently. Outside both, the mod lets go.
7. **Speed must gate lift.** With angle alone, any lean at walking pace flew. Now
   below `min_speed` the angle does nothing; lift ramps in over
   `min_speed..full_speed` (^0.7 curve) so the same angle at 12 m/s floats while
   at 24 m/s it lifts.
8. **A bad glide must never fall faster than vanilla.** With vehicle gravity off
   the script is the only thing pulling down. Easing toward the sink target with
   a 0.55 s time constant could decelerate the fall faster than gravity when the
   bike arrived while climbing. Descent is now clamped to `vz - 9.8 * dt`
   (`GRAVITY`).
9. **Ramp in.** The glide eases in over `ramp` seconds (`strength` 0 -> 1) rather
   than snapping on.
10. **Keep `dt`-robust.** Real tick rate is ~24 Hz, not the configured 60. A
    `safe_dt` of 0 on absurd `dt` prevents a hitching tick from throwing the
    bike.

## Local development environment

Use your own paths in place of the placeholders below. Nothing in this section is
specific to one machine.

| Thing | Where |
| --- | --- |
| Game folder | `<game folder>` (`game_scarlett_master.exe`, `appxmanifest.xml` version 1.0.2.1) |
| Runner with VISE | `<runner folder>` (`vodka.exe`, `larp.exe`, `victory.exe`, ...) |
| Repository checkout | `<repo>` (clone of https://github.com/RealDCLN/glideline) |
| Installed script | `<runner folder>\scripts\glideline.luau` + `scripts\fonts\` |
| Saved settings | `<runner folder>\scripts\.data\glideline.json` |
| Log | `<runner folder>\vise.log` |
| VISE bundle | Extracted official VISE Windows runner bundle (downloaded from the [VISE releases page](https://github.com/letilav0/VISE/releases) and verified against its `SHA256SUMS.txt`) |
| Offline Luau demo | From the VISE release/developer SDK matching your VISE version, if included |

`vise.ini` in the runner must have `enable_overlay = true`,
`enable_luau_watch = true`, `tick_hz = 60`. Only `plugins/vise-luau.asi` is needed by
GlideLine; the installer removes VISE's optional trainer, M&K, textures, VFS, locales,
example scripts, libraries and tools from a fresh install. `vise-manage.py` lives in
the extracted runner bundle under `tools/` (not in the runner folder): run
`python tools/vise-manage.py doctor --target "<runner folder>"` to check the
install, and `... install --target "<runner folder>" --bundle <zip>` to
reinstall or update VISE.

The VISE bundle and offline demo are not committed to this repo and may be removed
from temporary folders by cleanup. Download the latest runner bundle (and, if you
need it, the developer SDK/offline demo) from the
[VISE releases page](https://github.com/letilav0/VISE/releases) and verify it
against its `SHA256SUMS.txt`.

### Toggling while testing

- **VODKA launcher:** open **Mods** and use the **VISE** switch or the
  **`glideline.luau`** row. Changes apply on the next launch.
- **Other runners:** rename `<runner folder>\scripts\glideline.luau` to
  `glideline.luau.disabled` (or move it out of `scripts\`) to disable it. Rename it
  back to enable it.
- **In game:** the **VISE Menu -> Luau Scripts** page can enable or disable scripts
  live.

### Dev loop

1. Edit `<repo>\scripts\glideline.luau`.
2. Syntax/load check with the offline Luau harness (no game needed):

       @("", "", "", "quit") | & "<vise-offline-demo.exe>" --watch "<repo>\scripts" 2>&1 | Select-Object -First 12

   It should print `[Luau] [glideline] loaded vX.Y.Z on VISE ...`. A syntax error
   prints `Luau reload rejected` with a line number. The offline demo reports an
   older VISE version and has no natives; `natives=false` there is expected.
3. Copy the edited file (and any changed font) into `<runner folder>\scripts\`.
   With the game running, VISE reloads it ~250 ms after the save. You can also run
   `Install-GlideLine.cmd -RunnerDir "<runner folder>" -SkipVise` to copy the script
   and fonts without reinstalling VISE.
4. Play, watch the HUD, press Insert for the tuning window. When done, read
   `<runner folder>\vise.log`:

       Select-String -Path "<runner folder>\vise.log" -Pattern "glideline"

   If a script is disabled (name ends in `.disabled` or `.off`), it will not load;
   enable it again from the VODKA Mods tab, the VISE Menu or by renaming it back.
5. Bump `VERSION` in the script, the header comment and `CHANGELOG.md` for any
   user-visible change, then commit.

Reading the log: VISE buffers lines, so while the game is running `vise.log`
may lag behind; the full `[glideline]` block is reliable after exiting.

### Expected log lines

    [glideline] loaded v1.0.1 on VISE 0.4.0 (ABI 1.1), platform windows (natives=true, storage=true, hud=true, menu=true, armed=true)
    [glideline] all 10 required natives resolved
    [glideline] hud font loaded from scripts/fonts/Rajdhani-SemiBold.ttf
    [glideline] vehicle changed: class 8, bike=true
    [glideline] airtime peaked at 47 deg nose-up
    [glideline] glide started: 32 deg (off +2), 18.4 m/s, alt 6.2, vz -4.1
    [glideline] state pitch=31deg off=+1deg lift=0.99 glide=1.00 spd=0.62 |v|=21.4 vz=1.42->1.45 top=4deg strength=1.00 grav=true
    [glideline] glide ended (landed): 3.82s, 19.1 m/s, 0.4 m alt

Other variants: `hud font not found, HUD falls back to the overlay font (small)`,
`missing natives: ...`, failure logs for HUD/menu bridge registration, `unloaded
(<reason>)`.

## Testing checklist

After any change to the script, in this order:

1. Offline load check prints `loaded vX.Y.Z` with no `Luau reload rejected`.
2. In game, `vise.log` shows the load line with `natives=true, storage=true,
   hud=true, menu=true, armed=true`, followed by `all 10 required natives
   resolved`.
3. HUD appears top-right on a bike with readable Rajdhani text; press Insert,
   the GlideLine window opens and sliders move values live.
4. Get on a bicycle and a motorcycle. Spin/fall off a jump holding back:
   - right angle + speed => `GLIDING`, HUD timer runs, `glide started` in log;
   - land => `glide ended (landed)` and gravity is normal on the next jump;
   - jump without pulling back / too slow => no glide (AIRBORNE then GROUND);
   - pull way back past the window => `glide ended (over-rotated)`;
   - press F9 mid-glide => `glide ended (disabled)`, status `DISABLED - F9`;
     press F9 again => armed again.
5. Get in a car or off the bike mid-glide => `glide ended (vehicle change)` or
   `(on foot)`; bike falls normally afterwards (gravity restored).
6. Restart the game and confirm GlideLine starts armed even if you had toggled
   it off with F9 before quitting, and that tuned sliders persisted.
7. Reload the script while the game is running (save the file) and confirm the
   `loaded` block appears again and nothing stays stuck.

## Versioning and releases

Current released version: **v1.0.1** (tag `v1.0.1`, commit `78040d6`).
Earlier tags: `v1.0.0` (`23424cf`).

- During development the user wanted every version **below 1.0** while the feel
  was still being iterated; 1.0.0 was cut only when the user said it was good
  enough to release. Continue treating the published `1.0.x` line as stable:
  patch releases for fixes/hardening, new behaviour gets a minor bump or a new
  tuning setting, never silently change defaults that alter feel.
- When changing the script, update in the same commit: `VERSION` constant, the
  header comment at the top of the file, `CHANGELOG.md` (new section at top),
  and `docs/tuning.md` if defaults or the model changed.
- Commit identity used for this repo (there is no global git identity set for
  it):

      git -c user.name="DCLN" -c user.email="RealDCLN@users.noreply.github.com" commit -m "..."

  Keeping author/committer as `DCLN` keeps the public history consistent.
  Pushing `main` and tags to GitHub is what publishes a release; any separate
  local mirror or backup is not needed for that.

### Release steps

1. Bump version everywhere, update CHANGELOG, commit, push `main`.
2. Build the release zip. **Entries must use forward slashes** - PowerShell's
   `Compress-Archive` writes backslashes and extracts as one oddly named file on
   Linux/macOS. Use .NET `ZipFile` with `CreateEntryFromFile` and forward-slash
   entry names. The zip contains exactly:

       Install-GlideLine.cmd
       tools/Install-GlideLine.ps1
       scripts/glideline.luau
       scripts/fonts/Rajdhani-SemiBold.ttf
       scripts/fonts/OFL.txt
       docs/install.md
       docs/tuning.md
       README.md
       LICENSE

   The installer and the two player docs are included so the one-click installer
   and README links work from an extracted release. Keep `Install-GlideLine.cmd`
   next to the `tools/` folder in the zip; the script locates `scripts/` relative to
   its parent folder.

3. Generate `SHA256SUMS.txt` containing `<sha256>  glideline-vX.Y.Z.zip` (two
   spaces).
4. Tag and create the GitHub release:

       git tag -a vX.Y.Z -m "GlideLine vX.Y.Z"
       git push origin vX.Y.Z
       gh release create vX.Y.Z glideline-vX.Y.Z.zip SHA256SUMS.txt -R RealDCLN/glideline --title "GlideLine vX.Y.Z" --notes-file <notes.md>

5. Verify the uploaded release (`gh release view vX.Y.Z -R RealDCLN/glideline`)
   and that the zip lists forward-slash paths (`tar -tf` or `unzip -l`).

## Publishing status

- **GitHub:** public repo https://github.com/RealDCLN/glideline, MIT licence,
  topics set, wiki disabled, issue template in place. Latest release **v1.0.1**
  with zip + SHA256SUMS.txt. No social preview (not settable via API).
- **PortWatch (https://portwatch-vi.xyz/mods/):** **NOT submitted.** The user
  explicitly asked to hold off on PortWatch - only the GitHub repo was to go
  public for now. The ready-to-paste submission text is in
  [docs/portwatch.md](portwatch.md). Do not submit it without asking the user
  first. Before submitting, refresh the version tag there to the current release
  and note it still needs gallery screenshots (to be captured in gameplay; the
  form accepts raw.githubusercontent.com, github.com/user-attachments/assets,
  codeberg.org, gitlab.com and i.imgur.com links, up to 8, 16:9). Banner and
  icon URLs come from `assets/` via raw.githubusercontent.com.
- **Other runners:** only `vodka` on build 1.0.2.1 has been tested. VIctory,
  larp and foxhound are untested; the compatibility table in the README should
  only list ports someone has actually tried.

### Repo hygiene

The repo is public and was audited before v1.0.1:

- Attribution everywhere is **DCLN** (LICENSE, commits, README credits). The
  author's legal/personal first name and personal paths must not be committed.
  In docs use placeholders like `<runner folder>` or `%TEMP%`, not a path into a
  user's home folder.
- No e-mails other than the GitHub noreply address, no tokens, no absolute
  paths in tracked files. `.gitignore` keeps out `*.log` and `.data/`.
- PNG assets were checked for `tEXt`/`iTXt`/`zTXt`/`eXIf` chunks (only standard
  ones present). If you regenerate them, verify again and keep them 1280x720
  (banner) and 256x256 (icon).
- PortWatch policy: single-player only, no online cheats, no game files or
  binaries redistributed, source must live in the submitted repo and release
  links must stay inside the repo. GlideLine already complies - keep it that
  way.