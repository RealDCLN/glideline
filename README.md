# GlideLine

Bike gliding for GTA VI, on PC, through [VISE](https://portwatch-vi.xyz/mods/) (VI Script Extender).

In GTA V you could get a BMX or a motorbike to hover and glide for over a minute: get
airborne, lean the bike back, keep the throttle on. Rockstar patched it, players
complained, and it came back. GTA VI has its own version of this, but it needs two
characters and a helicopter to set up. GlideLine makes it a thing you can just do.

Get airborne, lean back, keep your speed. The bike stops falling like a brick and
turns its airspeed into lift. Lean further back to climb, ease off and it sinks
again. Bicycles and motorcycles both work.

## Requirements

- Grand Theft Auto VI on PC, build **1.0.2.1** (story mode only)
- [VISE](https://portwatch-vi.xyz/mods/) 0.4.0 or newer installed in your game runner
- Single-player. Do not use this online.

## Install

1. Get VISE installed for your build if you have not already.
2. Drop `scripts/glideline.luau` into `scripts/` next to the runner executable.
3. Launch the game. You should see `[glideline] loaded` in `vise.log`.

Full steps, including the usual runner folders, are in [docs/install.md](docs/install.md).

## Controls

| Key | What it does |
| --- | --- |
| F9 | Turn GlideLine on or off |
| Menu (Esc) -> Extensions -> GlideLine | Live tuning window and HUD toggle |

On a pad, lean back is the same input you use for a wheelie: hold back and keep the
throttle on.

## How it feels

It is not a scripted lift, and it is not a rocket either. Three things happen while
you are gliding:

- **Your momentum is never taken away.** The speed you arrived with keeps carrying
  you forward, so a long nose-up glide still travels a long way.
- **One angle works.** Like the original, there is a sweet spot about 37 degrees
  nose-up. Land on it and you creep upwards at a couple of metres per second. A
  little under it and you glide forward and gently down. Past it, the mod lets go
  and you fall the way the game normally drops you.
- **It ramps in.** The glide builds over the first second rather than snapping on,
  so the acceleration swells the way the original does.

A typical glide is a long, flat line forward that slowly gains height while you
hold the bike back. Drop the nose and you fall out of it immediately.

The menu has sliders for thrust, max climb, sink, glide response, ramp-up time,
cruise speed, max speed, minimum speed and minimum lean. Settings are saved
between sessions.

## Notes

- Story mode only. GlideLine writes vehicle velocity every tick and turns off
  gravity for the bike while you are gliding, so it is not something to point at
  another player.
- Speed and altitude numbers on the HUD are live game values, so they read
  differently depending on the bike and the port you run.
- Ports differ in how much they lean into bike physics. If a glide feels wrong on
  yours, open an issue with the port name and what you saw.

## Licence

MIT, see [LICENSE](LICENSE).
