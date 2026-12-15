![GlideLine](assets/banner.png)

# GlideLine

Bike gliding for GTA VI on PC, through [VISE](https://portwatch-vi.xyz/mods/) (VI Script Extender).

In GTA V you could get a BMX or a motorbike to hover and glide for over a minute: get
airborne, lean the bike back, keep the throttle on. Rockstar patched it, players
complained, and it came back. GTA VI has its own version of this, but it takes two
characters and a helicopter to set up. GlideLine makes it something you can just do.

It does not touch game files, archives or handling data. It is one Luau script that
reads the bike's pitch, speed and altitude through VISE natives and drives the bike
while you are in the air.

## What it does

- **Bicycles and motorcycles both.** Anything the game reports as a bike or a bicycle
  class, including custom models.
- **Speed first, then angle.** Below about 29 km/h the angle does nothing at all, and
  lift builds with speed up to about 85 km/h. A slow bike floats; a fast one climbs.
- **Two angle bands.** Within 12 degrees of the sweet spot (30 degrees nose-up) you
  climb. Within 28 degrees you still glide, keeping your momentum and sinking slowly.
  Past that the mod lets go and the game drops you the way it normally would.
- **Momentum is never taken away.** The speed you arrive with carries you forward, so
  a long nose-up glide still travels a long way.
- **It ramps in.** The glide builds over the first second rather than snapping on.
- **It cleans up after itself.** Gravity is restored on landing, on foot, on vehicle
  change, on disable and on script unload.

## Requirements

- Grand Theft Auto VI on PC, build **1.0.2.1**, story mode only
- [VISE](https://portwatch-vi.xyz/mods/) 0.4.0 or newer
- Windows x64

## Install

1. Install VISE into the folder that holds the executable you launch the game with.
2. Copy the `scripts` folder from the release into that same folder.

You should end up with:

    <runner folder>/
      scripts/
        glideline.luau
        fonts/Rajdhani-SemiBold.ttf

The font is optional. Without it the HUD falls back to the overlay's own font, which
is smaller. Nothing else in the game folder is modified.

Full steps, including how to check the install, are in [docs/install.md](docs/install.md).

## Controls

| Input | Action |
| --- | --- |
| F9 | Turn GlideLine on or off |
| Insert | Open the VISE overlay: HUD, live tuning, settings |
| Lean back + throttle | The glide itself |

On a pad, lean back is the same input you use for a wheelie: hold back and keep the
throttle on.

## How it feels

Get the bike up to speed, find something to launch off, and pull back as you leave the
ground. The HUD in the top right tells you what the bike is doing:

    GLIDELINE
    GLIDING                    3.4s  92 km/h
    pitch 31  off +1  lift 99  glide 99

- `pitch` is the bike's nose-up angle in degrees.
- `off` is how far that is from the perfect angle, 30 degrees.
- `lift` is how much climb that angle is currently worth, 0 to 100.
- `glide` is whether you are gliding at all, 0 to 100.

A good glide is a long, flat line forward that slowly gains height. Drop the nose and
you fall out of it immediately. Pull too far back and you fall the other way. Getting
it exactly right is hard, which is the point; being roughly right still carries you.

## Settings

All of these are sliders or checkboxes in the overlay (Insert), saved between
sessions in `scripts/.data/glideline.json`.

| Setting | Default | What it does |
| --- | --- | --- |
| Perfect pitch | 30 | Degrees nose-up that gives the most lift |
| Fly window | 12 | Degrees off the sweet spot that still climb |
| Glide window | 28 | Degrees off the sweet spot that still glide at all |
| Max climb | 3.0 | m/s, on the sweet spot at full speed |
| Sink | 0.6 | m/s, descent at the edge of the glide window |
| Thrust | 3.0 | m/s^2 added along your direction of travel |
| Response | 0.55 | Seconds, how gently vertical speed eases to its target |
| Ramp-up | 0.8 | Seconds for the glide to reach full strength |
| Cruise speed | 45 | m/s, above which speed bleeds off instead of building |
| Max speed | 70 | m/s hard cap |
| Min speed | 8 | m/s below which the angle does nothing (about 29 km/h) |
| Full lift at | 24 | m/s at which lift reaches 100% (about 85 km/h) |
| Min height | 1.2 | Metres above ground needed to start a glide |
| Require throttle | off | Only glide while W or RT is held |

The full model, plus what to change when it feels wrong, is in
[docs/tuning.md](docs/tuning.md).

## Compatibility

| Runner | Build | Status |
| --- | --- | --- |
| vodka (Windows) | 1.0.2.1 | tested |

The script uses only natives that VISE has verified for build 1.0.2.1 and no memory
patches, so it should survive game updates that VISE itself survives. Other runners
are untested rather than unsupported.

## Troubleshooting

- **`[glideline] loaded ... natives=false` in `vise.log`** — VISE found the runner but
  not the game image. Either the build is not 1.0.2.1 or VISE is installed next to the
  wrong executable.
- **Nothing happens in the air** — check the HUD: if `pitch` is far from 30 or the
  speed is under 29 km/h, that is the mod working correctly. See the tuning guide.
- **F9 does nothing** — the mod starts enabled on every launch. If the HUD shows
  `DISABLED - F9`, something toggled it; press F9 again.
- **No HUD at all** — the overlay is off. Set `enable_overlay = true` in `vise.ini`
  next to the runner and restart the game, then press Insert.
- **`missing natives: ...` in `vise.log`** — the game build has moved one of the
  natives GlideLine is built on. It will not guess: the mod stays loaded but inert.
  Check for a VISE update that covers your build. The load line above it says which
  VISE version and ABI you are on.
- **`no HUD bridge in this VISE build`** — the overlay is not available, so there is
  no readout and no settings window. The glide still works; F9 still toggles it.

## Known limitations

- **Bicycles and motorcycles only.** Cars, trucks, boats and anything the game does
  not class as a bike or bicycle are ignored.
- **Story mode only.** This is a single-player physics mod. Nothing here is meant for
  online play.
- **Not every jump works.** The bike has to be airborne, more than 1.2 m up, inside the
  glide window, and doing more than 29 km/h. Below that the modifier deliberately does
  nothing, the same way an unmodified bike would.
- **Validated on build 1.0.2.1 only.** A game update can move a native out from under
  it; when that happens `vise.log` names the missing natives and the mod stays inert
  rather than guessing.
- **Settings are per script file.** They live in `scripts/.data/glideline.json` and
  survive updates. Delete that file to reset everything.

## Development

Working on the code? [docs/development.md](docs/development.md) explains how the
script works, the natives it calls, the local dev loop and offline load check, the
history behind the physics tuning, and how releases are built.

## Uninstall

Delete `scripts/glideline.luau` and `scripts/fonts/Rajdhani-SemiBold.ttf`. Nothing
else is touched.

## Credits and licence

Font: [Rajdhani](https://fonts.google.com/specimen/Rajdhani) by Indian Type Foundry,
SIL Open Font License 1.1, included as `scripts/fonts/OFL.txt`.

GlideLine is MIT licensed, copyright DCLN. See [LICENSE](LICENSE).