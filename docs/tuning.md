# Tuning

Every value here is a slider in the in-game menu (Menu -> Extensions -> GlideLine)
and is saved to `scripts/.data/glideline.json`. The same numbers are the defaults
in the `cfg` table at the top of `glideline.luau`.

| Setting | Default | What it does |
| --- | --- | --- |
| Thrust | 3.0 | m/s^2 added along the bike's heading while gliding. Gentle on purpose: with the vehicle's own gravity off, your momentum already carries you. |
| Max climb | 2.0 | m/s. The most upward speed you can reach, and only when you are exactly on the sweet spot. This caps a glide at a few degrees of climb. |
| Sink | 1.2 | m/s. How fast you descend when you are barely leaning back at all. |
| Response | 0.55 | Seconds. How gently vertical speed eases toward its target. Higher feels heavier and more progressive, lower feels snappier. |
| Ramp-up | 0.8 | Seconds for the glide to reach full strength after it engages. This is the "it builds up" part. |
| Cruise speed | 45.0 | m/s. Only speed above this bleeds off, so normal glides never lose momentum. |
| Max speed | 70.0 | m/s hard cap. |
| Min speed | 6.0 | m/s needed to start a glide (about 22 km/h). |
| Perfect lean | 0.60 | The angle that flies, as the forward vector's vertical component. 0.60 is about 37 degrees nose-up. |
| Window | 0.075 | How far either side of the sweet spot still flies at all, in the same units. 0.075 is roughly plus or minus 4 degrees. Outside it, the mod lets go and you fall normally. |
| Min height | 1.2 | Metres above ground needed to start a glide, so wheelies and kerbs do not count. |
| Require throttle | off | When on, you have to hold W or RT to keep gliding. |
| Gravity off value | false | What gets sent to `SET_VEHICLE_GRAVITY` during a glide. Only change it if a port turns out to have the polarity backwards. |

## The model

Horizontal and vertical are handled separately, which is what keeps the glide flat.

```
heading = forward vector flattened to the ground plane
hs      = |v.xy| + thrust * strength * dt        -- momentum kept, plus a push
dir     = v.xy, eased toward heading only while heading . v.xy > 0.15
off     = |forward.z - perfect_lean|            -- distance from the sweet spot
support = 1 - (off / window)^2                  -- 1 at the sweet spot, 0 at the edge
target  = max_climb * support * (0.4 + 0.6 * speed_factor)
        - sink * (1 - support)                  -- m/s
v.z     = v.z + (target - v.z) * dt / response  -- eased, never integrated
engage  when off < window; release when off > window * 1.6
```

`strength` ramps from 0 to 1 over `Ramp-up` seconds, so nothing is applied instantly.

Vertical speed is a target that gets chased, not a force that gets integrated. That
is deliberate. Integrating a thrust vector pointed along the bike is what made
earlier builds climb straight up: as the nose passed 45 degrees the horizontal part
of the thrust vanished while the vertical part kept growing, and there was nothing
left to pull the trajectory back down. A chased target can never overshoot, so the
worst case is `Max climb` metres per second.

Horizontal momentum is never damped at normal speeds. The only thing that ever
takes speed away is the bleed above cruise speed.

The window is what makes the trick a trick. Lift is not a function of how far
back you lean: it peaks at one angle and falls to zero at the edge of the window.
Flat enough and you are just flying forward on momentum. Dead on the sweet spot and
you creep upwards. Past the window the mod releases the bike and you fall the way
the game normally drops you.

The engage and release bands differ on purpose (window for engaging, 1.6x window
for staying in it) so holding a good angle does not flicker on and off.

The direction guard matters more than it looks. Past 90 degrees of pitch the
flattened forward vector points behind you, so an unguarded "steer toward the
bike" turned glides into a reverse: the mod braked you to a stop and then pushed
you the other way. Alignment now only applies when the bike's facing and your
travel still agree, so speed can fall but direction cannot invert.

## Practical starting points

- Still too easy to hold: narrow Window toward 0.04, which is roughly plus or
  minus 2 degrees.
- Too punishing to find: widen Window toward 0.12.
- Sweet spot feels like the wrong angle: move Perfect lean. Lower is flatter,
  higher is more nose-up.
- Cannot hold height at all: raise Max climb toward 4, or lower Sink toward 0.5.
- Sinks too fast when you ease off: lower Sink toward 0.5.
- Feels like a suggestion rather than a glide: raise Thrust toward 6-8, raise Max climb.
- Builds up too fast: raise Ramp-up toward 1.5.
- Loses forward speed: raise Cruise speed, the bleed is the only thing that ever
  takes speed away.
- Wants to be harder to start: raise Min lean toward 0.5 and Min height toward 2.5.
- Wants the original trick's rule that you must keep the throttle on: tick
  Require throttle.

## Reading the debug log

With `Log state to vise.log` on, a gliding bike writes four lines a second:

```
[glideline] state v=(12.4,3.1,1.8) |v|=12.9 lean=0.71 alt=8.2 vz=1.80->1.90 top=8 deg strength=1.00 grav=false
```

`top` is the angle of your trajectory in degrees, which is the number that matters.
On a flat glide it should sit in single digits; if it reads 40+, the glide is
climbing far too steeply for the speed you are carrying.

## Tuning for a specific port

Ports ship different physics builds and their own bike handling. If one port is
consistently floatier, the cleanest fix is a small per-port default at the top of
the script instead of forcing one number everywhere. Open an issue with the port
name, the bike, and the numbers from the HUD.