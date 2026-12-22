![GlideLine](assets/banner.png)

# GlideLine

Bike gliding for GTA VI on PC, through [VISE](https://github.com/letilav0/VISE) (VI Script Extender).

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
- [VISE](https://github.com/letilav0/VISE/releases) **0.4.0 or newer**
- Windows x64

## Install

### Quick install (Windows, recommended)

The repository includes a one-click installer. Download this repository (green
**Code** button -> **Download ZIP**), extract it, then double-click
**`Install-GlideLine.cmd`**.

The installer:

- finds VODKA or another common runner folder, or asks you for it;
- installs [VISE](https://github.com/letilav0/VISE/releases) if it is not already
  present, downloading the latest official Windows runner bundle and checking its
  SHA-256 against VISE's `SHA256SUMS.txt`;
- copies `glideline.luau` and its HUD font into `<runner folder>\scripts`;
- leaves existing files backed up beside the originals before replacing them;
- never modifies game files or saves.

You can also run it from a terminal. `-RunnerDir` is the folder that contains
`vodka.exe` (or `larp.exe`, `victory.exe`, ...):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1 -RunnerDir "<runner folder>"
```

If VISE is already installed, the installer keeps it. Useful options:

| Option | Effect |
| --- | --- |
| `-ForceVise` | Update or reinstall VISE even if it is already present |
| `-SkipVise` | Only copy GlideLine's files (for example, to update the script) |
| `-ViseBundle "<path>"` | Use a local VISE runner bundle ZIP or extracted folder instead of downloading |

Run `Get-Help .\tools\Install-GlideLine.ps1 -Detailed` for the built-in help.

### Manual install (about a minute)

1. Install VISE 0.4.0 or newer into the folder that holds the executable you launch
   the game with (`vodka.exe`, `larp.exe`, `victory.exe`, `foxhound.exe`, ...). The
   VISE Windows runner bundle includes `Install-VISE.cmd`; you can also use its
   `tools\vise-manage.py` CLI.

   VODKA users: this is the folder that contains `vodka.exe`. The VODKA launcher
   shows it under **Settings -> Launcher -> Folders**.

2. Copy the release's `scripts` folder over the runner's `scripts` folder:

   ```
   <runner folder>/
     scripts/
       glideline.luau
       fonts/
         Rajdhani-SemiBold.ttf
         OFL.txt
   ```

3. Start the game normally.

The font is optional. Without it the HUD falls back to the overlay's own font, which
is smaller. Nothing else in the game folder is modified.

For a longer walkthrough (including verification, toggling, updating, uninstalling
and troubleshooting), see [docs/install.md](docs/install.md).

## Verify it works

When the game starts, VISE writes `<runner folder>\vise.log`. A healthy install
contains lines like:

```
[glideline] loaded v1.0.1 on VISE ... platform windows (natives=true, storage=true, hud=true, menu=true, armed=true)
[glideline] all 10 required natives resolved
```

Then get on a bicycle or motorcycle, build some speed (about 85 km/h or more on a
motorbike), pull back as you leave the ground and keep the throttle on. The HUD in
the top right turns green and says `GLIDING` with a timer.

Press **Insert** at any time for the overlay: the GlideLine window has the status,
the HUD toggle and every tuning slider.

## Turn GlideLine on or off

- **VODKA launcher:** open **Mods**. VISE has its own section, separate from **Native
  mods**. Use the **VISE** switch to turn VISE on or off, or toggle the
  **`glideline.luau`** row to switch just this mod. Keep `vise-luau.asi` enabled for
  scripts to run. Close the game before switching; changes apply on the next launch.
- **Other runners:** rename `<runner folder>\scripts\glideline.luau` to
  `glideline.luau.disabled` (or move it out) to disable it. Rename it back to enable
  it. Alternatively use the **Luau Scripts** page in the VISE Menu.
- **In game:** press **F9** to toggle GlideLine for the current session. It always
  starts enabled again on the next launch. Press **Insert** for the VISE overlay.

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

```
GLIDELINE
GLIDING                    3.4s  92 km/h
pitch 31  off +1  lift 99  glide 99
```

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
with VISE are untested rather than unsupported.

## Troubleshooting

- **`[glideline] loaded ... natives=false` in `vise.log`** - VISE found the runner
  but not the game image. Either the build is not 1.0.2.1, or VISE is installed next
  to the wrong executable. Make sure VISE is in the same folder as the executable you
  actually launch.
- **Nothing happens in the air** - check the HUD: if `pitch` is far from 30 or the
  speed is under 29 km/h, that is the mod working correctly. See the tuning guide.
- **F9 does nothing** - the mod starts enabled on every launch. If the HUD shows
  `DISABLED - F9`, something toggled it; press F9 again. If another overlay also
  uses F9 (for example VODKA's performance overlay), change that overlay's key so
  the two do not conflict.
- **No HUD at all** - the overlay is off. Set `enable_overlay = true` under `[vise]`
  in `vise.ini` next to the runner and restart the game, then press Insert.
- **`missing natives: ...` in `vise.log`** - the game build has moved one of the
  natives GlideLine is built on. It will not guess: the mod stays loaded but inert.
  Check for a VISE update that covers your build. The load line above it says which
  VISE version and ABI you are on.
- **`no HUD bridge in this VISE build`** - the overlay is not available, so there is
  no readout and no settings window. The glide still works; F9 still toggles it.

More help is in [docs/install.md](docs/install.md#troubleshooting).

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

1. Close the game.
2. Delete `scripts/glideline.luau` and `scripts/fonts/Rajdhani-SemiBold.ttf` from the
   runner folder. You can also delete `scripts/.data/glideline.json` to remove saved
   settings.
3. If you no longer want VISE, run its uninstaller (`Install-VISE.cmd /uninstall
   "<runner folder>"` from the VISE bundle) or remove VISE's files. Other VISE scripts
   and plugins are not touched by removing GlideLine.

Nothing else in the game folder is modified.

## Credits and licence

Font: [Rajdhani](https://fonts.google.com/specimen/Rajdhani) by Indian Type Foundry,
SIL Open Font License 1.1, included as `scripts/fonts/OFL.txt`.

GlideLine is MIT licensed, copyright DCLN. See [LICENSE](LICENSE).
