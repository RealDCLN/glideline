# Tuning

Every value here is a slider in the in-game menu (Menu -> Extensions -> GlideLine)
and is saved to `scripts/.data/glideline.json`. The same numbers are the defaults
in the `cfg` table at the top of `glideline.luau`.

| Setting | Default | What it does |
| --- | --- | --- |
| Thrust | 3.0 | m/s^2 added along the bike's heading while gliding. Gentle on purpose: with the vehicle's own gravity off, your momentum already carries you. |
| Max climb | 2.5 | m/s. The most upward speed a full pull at full speed can reach. This is the anti-rocket knob. |
| Sink | 1.2 | m/s. How fast you descend when you are barely leaning back at all. |
| Response | 0.55 | Seconds. How gently vertical speed eases toward its target. Higher feels heavier and more progressive, lower feels snappier. |
| Ramp-up | 0.8 | Seconds for the glide to reach full strength after it engages. This is the "it builds up" part. |
| Cruise speed | 45.0 | m/s. Only speed above this bleeds off, so normal glides never lose momentum. |
| Max speed | 70.0 | m/s hard cap. |
| Min speed | 6.0 | m/s needed to start a glide (about 22 km/h). |
| Min lean | 0.22 | How far back the bike has to be to start a glide, as the forward vector's vertical component (0.22 is about 13 degrees). |
| Min height | 1.2 | Metres above ground needed to start a glide, so wheelies and kerbs do not count. |
| Require throttle | off | When on, you have to hold W or RT to keep gliding. |
| Gravity off value | false | What gets sent to `SET_VEHICLE_GRAVITY` during a glide. Only change it if a port turns out to have the polarity backwards. |

## The model

Horizontal and vertical are handled separately, which is what keeps the glide flat.

```
heading = forward vector flattened to the ground plane
hs      = |v.xy| + thrust * strength * dt        -- momentum kept, plus a push
dir     = v.xy, eased toward heading only while heading . v.xy > 0.15
lean    = (forward.z - min_lean) / (1 - min_lean)
auth    = lean * (0.35 + 0.65 * speed_factor)
target  = max_climb * auth - sink * (1 - auth)   -- m/s
v.z     = v.z + (target - v.z) * dt / response  -- eased, never integrated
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

The direction guard matters more than it looks. Past 90 degrees of pitch the
flattened forward vector points behind you, so an unguarded "steer toward the
bike" turned glides into a reverse: the mod braked you to a stop and then pushed
you the other way. Alignment now only applies when the bike's facing and your
travel still agree, so speed can fall but direction cannot invert.

## Practical starting points

- Still too vertical: lower Max climb to 1.0-1.5 and raise Response toward 0.8.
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