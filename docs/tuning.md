# Tuning

Every value here is a slider in the in-game menu (Menu -> Extensions -> GlideLine)
and is saved to `scripts/.data/glideline.json`. The same numbers are the defaults
in the `cfg` table at the top of `glideline.luau`.

| Setting | Default | What it does |
| --- | --- | --- |
| Perfect pitch | 37 | Degrees nose-up at the sweet spot. Lower is flatter, higher is more nose-up. |
| Window | 7 | Degrees either side of the sweet spot that still flies at all. Outside it the mod lets go and the game drops you normally. |
| Max climb | 2.5 | m/s. The most upward speed you can reach, and only when you are on the sweet spot. |
| Sink | 0.8 | m/s. How fast you descend when you are at the edge of the band. |
| Thrust | 3.0 | m/s^2 added along the direction you are already travelling. |
| Response | 0.55 | Seconds. How gently vertical speed eases toward its target. |
| Ramp-up | 0.8 | Seconds for the glide to reach full strength after it engages. |
| Cruise speed | 45.0 | m/s. Only speed above this bleeds off, so normal glides never lose momentum. |
| Max speed | 70.0 | m/s hard cap. |
| Min speed | 6.0 | m/s needed to start a glide (about 22 km/h). |
| Min height | 1.2 | Metres above ground needed to start a glide, so wheelies and kerbs do not count. |
| Require throttle | off | When on, you have to hold W or RT to keep gliding. |
| Gravity off value | false | What gets sent to `SET_VEHICLE_GRAVITY` during a glide. Only change it if a port turns out to have the polarity backwards. |

## The model

```
pitch   = asin(forward.z) in degrees
off     = |pitch - perfect_pitch|
off / window > 1  -> no glide at all, you fall normally
support = 1 - (off / window)^3                  -- 1 on the sweet spot, 0 at the edge
target  = max_climb * support * (0.4 + 0.6 * speed / max_speed)
        - sink * (1 - support)                  -- m/s
v.z     = ease(v.z -> target, dt / response)    -- but never drop faster than 9.8
```

Support is cubed rather than squared on purpose. Squared gives a spike: the middle
of the band is easy to leave and there is almost no usable width. Cubed keeps a
real plateau at the top, so a couple of degrees off still flies properly, and it
falls away quickly near the edge where you want the trick to stop working.

## The descent cap

While a glide is running the vehicle's own gravity is switched off, which means
this script is the only thing pulling you down. An earlier build eased vertical
speed toward the sink target with a 0.55 s time constant, which for a bike that
arrived still climbing was roughly double gravity: an imperfect glide fell harder
than if the mod were not installed. Descent is now clamped to 9.8 m/s^2, so a bad
glide is never worse than vanilla.

## Practical starting points

- Cannot get it to hold at all: widen Window toward 12, or lower Min speed.
- Too forgiving: narrow Window toward 4.
- Sweet spot feels like the wrong angle: move Perfect pitch. Anything from about
  25 to 50 is plausible depending on the bike.
- Climbs too much when it is right: lower Max climb toward 1.0.
- Glides forward but always sinks: lower Sink toward 0.3, or raise Max climb.
- Want it to require pedalling: tick Require throttle.

## Reading the debug log

With `Log state to vise.log` on, a gliding bike writes four lines a second:

```
[glideline] state pitch=37deg off=+1deg sup=0.98 |v|=31.4 vz=1.42->1.45 top=3deg strength=1.00 grav=false
```

`pitch` and `off` are what you need: `off` is how far you are from the sweet spot
in degrees, and it has to stay under Window for the glide to continue at all.
`top` is the angle of your trajectory in degrees; on a good glide it sits in the
low single digits.

## Tuning for a specific port

Ports ship different physics builds and their own bike handling. If one port is
consistently floatier, the cleanest fix is a small per-port default at the top of
the script instead of forcing one number everywhere. Open an issue with the port
name, the bike, and the numbers from the HUD.