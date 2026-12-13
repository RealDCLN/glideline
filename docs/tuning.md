# Tuning

Every value here is a slider in the in-game overlay (press Insert, then GlideLine)
and is saved to `scripts/.data/glideline.json`. The same numbers are the defaults
in the `cfg` table at the top of `glideline.luau`.

| Setting | Default | What it does |
| --- | --- | --- |
| Perfect pitch | 30 | Degrees nose-up at the sweet spot. Lower is flatter, higher is more nose-up. |
| Fly window | 12 | Degrees off the sweet spot that still give climb. Outside this you glide but do not fly. |
| Glide window | 28 | Degrees off the sweet spot that still glide at all. Outside it the mod lets go and the game drops you normally. |
| Max climb | 3.0 | m/s. The most upward speed you can reach, on the sweet spot at full speed. |
| Sink | 0.6 | m/s. How fast you descend when you are at the edge of the band. |
| Thrust | 3.0 | m/s^2 added along the direction you are already travelling. |
| Response | 0.55 | Seconds. How gently vertical speed eases toward its target. |
| Ramp-up | 0.8 | Seconds for the glide to reach full strength after it engages. |
| Cruise speed | 45.0 | m/s. Only speed above this bleeds off, so normal glides never lose momentum. |
| Max speed | 70.0 | m/s hard cap. |
| Min speed | 8.0 | m/s below which the angle does nothing at all (about 29 km/h). |
| Full lift at | 24.0 | m/s at which the bike gives 100% of its lift. Half that speed gives roughly half the climb. |
| Min height | 1.2 | Metres above ground needed to start a glide, so wheelies and kerbs do not count. |
| Require throttle | off | When on, you have to hold W or RT to keep gliding. |
| Gravity off value | false | What gets sent to `SET_VEHICLE_GRAVITY` during a glide. Only change it if a port turns out to have the polarity backwards. |

## The model

```
pitch   = asin(forward.z) in degrees
off     = |pitch - perfect_pitch|
off / glide_window > 1  -> no glide at all, you fall normally

lift    = 1 - (off / fly_window)^2        -- climb, 1 on the sweet spot, 0 outside
glide   = 1 - (off / glide_window)^2      -- glide at all, 1 on the sweet spot, 0 at the edge
speedF  = clamp((speed - min_speed) / (full_lift_at - min_speed), 0, 1)^0.7

target  = max_climb * lift * speedF - sink * (1 - glide)   -- m/s
v.z     = ease(v.z -> target, dt / response)              -- never faster than 9.8 down
```

Two separate bands, because the trick has two halves. Being a couple of degrees
off the sweet spot costs you climb but you keep gliding, and it takes 28 degrees
of error before the mod lets go entirely. That is deliberate: the angle should be
hard to get exactly right and easy to be roughly right.

Speed matters as much as angle. Below Min speed the angle does nothing at all, and
the climb grows with speed until Full lift at. The same 30 degrees at 12 m/s is a
weak float; at 24 m/s it lifts properly.

## The descent cap

While a glide is running the vehicle's own gravity is switched off, which means
this script is the only thing pulling you down. An earlier build eased vertical
speed toward the sink target with a 0.55 s time constant, which for a bike that
arrived still climbing was roughly double gravity: an imperfect glide fell harder
than if the mod were not installed. Descent is now clamped to 9.8 m/s^2, so a bad
glide is never worse than vanilla.

## Practical starting points

- Cannot get it to hold at all: lower Min speed toward 5, or widen Glide window.
- Glides but never climbs: raise Max climb, or lower Full lift at so you reach full
  lift sooner.
- Too forgiving: narrow Fly window toward 6.
- Sweet spot feels like the wrong angle: move Perfect pitch. Anything from about
  25 to 50 is plausible depending on the bike.
- Climbs too much when it is right: lower Max climb toward 1.0.
- Glides forward but always sinks: lower Sink toward 0.3, or raise Max climb.
- Want it to require pedalling: tick Require throttle.

## Reading the debug log

With `Log state to vise.log` on, a gliding bike writes four lines a second:

```
[glideline] state pitch=30deg off=+0deg lift=1.00 glide=1.00 spd=0.62 |v|=31.4 vz=1.42->1.45 top=3deg strength=1.00 grav=false
```

`off` is how far you are from the sweet spot in degrees. `lift` is how much climb
that is currently worth, `glide` is whether you are gliding at all, and `spd` is
the speed factor: 1.00 means you are at Full lift at and above. `top` is the angle
of your trajectory in degrees; on a good glide it sits in the low single digits.

## Tuning for a specific port

Ports ship different physics builds and their own bike handling. If one port is
consistently floatier, the cleanest fix is a small per-port default at the top of
the script instead of forcing one number everywhere. Open an issue with the port
name, the bike, and the numbers from the HUD.