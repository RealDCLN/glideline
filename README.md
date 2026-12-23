![GlideLine](assets/banner.png)

# GlideLine

Bike gliding for GTA VI on PC, through [VISE](https://github.com/letilav0/VISE) (VI Script Extender).

In GTA V you could get a BMX or motorbike to hover and glide by leaning back with
speed on. GTA VI has its own version, but it takes two characters and a helicopter.
GlideLine makes it something you can just do.

It does not touch game files, archives or handling data. It is one Luau script that
reads the bike's pitch, speed and altitude through VISE natives and drives the bike
while you are in the air.

## What it does

- **Bicycles and motorcycles** - anything the game reports as a bike class, including
  custom models.
- **Speed gates lift** - nothing below about 29 km/h; lift builds up to about 85 km/h.
- **Two angle bands** - within 12 degrees of 30 degrees nose-up you climb; within 28
  degrees you keep gliding and sink slowly; past that you fall normally.
- **Momentum is kept**, the glide ramps in over the first second, and gravity is
  always restored on landing, dismount, disable or unload.
- **HUD and live tuning** - top-right readout plus an overlay window (Insert) with
  sliders saved between sessions.

## Requirements

- Grand Theft Auto VI on PC, build **1.0.2.1**, story mode only
- Windows x64
- [VISE](https://github.com/letilav0/VISE/releases) **0.4.0 or newer**

## Install

### Automatic (Windows, recommended)

Download this repository (**Code -> Download ZIP**), extract it, and double-click
**`Install-GlideLine.cmd`**.

The installer:

- finds VODKA or another runner folder, or asks you for it;
- installs the **minimum VISE runtime** if VISE is not already present:
  `vise_core.dll`, `xinput1_4.dll`, `vise.ini`, `profiles/` and
  `plugins/vise-luau.asi`;
- leaves out VISE's optional extras: trainer/menu (`vise-menu.asi`), mouse and
  keyboard (`vise-mnk.asi`), textures (`vise-textures.asi`), VFS (`vise-vfs.asi`),
  locales, example scripts, libraries and tools;
- copies `glideline.luau` and its HUD font into `<runner folder>\scripts`;
- backs up files it replaces and never touches game files or saves.

If VISE is already installed, the installer keeps it and only copies GlideLine's
files. PowerShell users can run it directly:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1 -RunnerDir "<runner folder>"
```

| Option | Effect |
| --- | --- |
| `-ForceVise` | Update or reinstall VISE even if it is already present |
| `-SkipVise` | Only copy GlideLine's files |
| `-ViseBundle "<path>"` | Use a local VISE runner bundle ZIP/folder instead of downloading |
| `-KeepViseExtras` | Keep the optional VISE bundle extras instead of trimming them |

### Manual (minimum files)

1. Install [VISE](https://github.com/letilav0/VISE/releases) 0.4.0 or newer into the
   runner folder (the folder that contains `vodka.exe` or your runner executable).
2. Copy these files into the runner folder:

   ```
   <runner folder>/
     vise_core.dll
     xinput1_4.dll
     vise.ini                    (enable_overlay = true, enable_luau_watch = true)
     profiles/
       1.0.2.1.json
       natives.1.0.2.1.json
     plugins/
       vise-luau.asi
     scripts/
       glideline.luau
       fonts/Rajdhani-SemiBold.ttf
       fonts/OFL.txt
   ```

Do not put `glideline.luau` in `scripts\lib\`. VISE's own installer also adds a trainer
and other optional plugins; GlideLine does not need them. The automatic installer
trims them for you.

Full steps, checks and troubleshooting: [docs/install.md](docs/install.md).

## Verify it works

Start the game normally. In `<runner folder>\vise.log` you should see:

```
[glideline] loaded v1.0.1 on VISE ...
[glideline] all 10 required natives resolved
```

Get on a bicycle or motorcycle, reach about 85 km/h, pull back as you leave the ground
and keep the throttle on. The top-right HUD turns green and says `GLIDING` with a
timer. Press **Insert** for the VISE overlay and GlideLine settings window.

## Turn GlideLine on or off

- **VODKA launcher:** open **Mods**. Use the **VISE** switch for the loader, or the
  **`glideline.luau`** row for just this mod. Keep `vise-luau.asi` enabled. Close the
  game before switching; changes apply on the next launch.
- **Other runners:** rename `<runner folder>\scripts\glideline.luau` to
  `glideline.luau.disabled` (or move it out) to disable it; rename it back to enable.
- **In game:** **F9** toggles GlideLine for the session (it starts enabled on every
  launch). **Insert** opens the overlay.

## Controls

| Input | Action |
| --- | --- |
| F9 | Turn GlideLine on or off |
| Insert | Open the VISE overlay: HUD, live tuning, settings |
| Lean back + throttle | The glide itself |

On a pad, lean back is the same input as a wheelie: hold back and keep the throttle on.

## Settings

Every value is a slider in the overlay (Insert) and is saved in
`scripts/.data/glideline.json`. The defaults, model and tuning advice are in
[docs/tuning.md](docs/tuning.md).

## Compatibility

| Runner | Build | Status |
| --- | --- | --- |
| vodka (Windows) | 1.0.2.1 | tested |

The script uses only natives VISE has verified for build 1.0.2.1 and makes no memory
patches. Other VISE runners are untested rather than unsupported.

## Troubleshooting

- **`[glideline] loaded ... natives=false`** - VISE found the runner but not the game.
  Check the game build is 1.0.2.1 and VISE is next to the executable you actually
  launch.
- **`missing natives: ...`** - the game build moved a native GlideLine needs. Update
  VISE and GlideLine; the mod stays inert rather than guessing.
- **No HUD** - set `enable_overlay = true` under `[vise]` in `vise.ini` and restart.
- **Nothing happens in the air** - check the HUD: pitch should be near 30 degrees and
  speed above 29 km/h. See [docs/tuning.md](docs/tuning.md).
- **F9 conflicts** - some overlays also use F9 (for example VODKA's performance
  overlay). Change that overlay's key, or check the HUD for `DISABLED - F9`.
- **Nothing loads** - `glideline.luau` must be directly in `scripts\`, `vise-luau.asi`
  must be enabled, and `vise.log` should exist next to the runner.

## Known limitations

- Bicycles and motorcycles only.
- Story mode only; not meant for online play.
- Validated on build 1.0.2.1 only.
- Settings belong to the script file; delete `scripts/.data/glideline.json` to reset.

## Uninstall

Close the game, then delete `scripts/glideline.luau`, `scripts/fonts/Rajdhani-SemiBold.ttf`
and (optionally) `scripts/.data/glideline.json`. To remove VISE as well, run
`Install-VISE.cmd /uninstall "<runner folder>"` from the VISE bundle or delete the
VISE files listed above. Nothing else in the game folder is modified.

## Development

Working on the script? See [docs/development.md](docs/development.md).

## Credits and licence

Font: [Rajdhani](https://fonts.google.com/specimen/Rajdhani) by Indian Type Foundry,
SIL Open Font License 1.1 (`scripts/fonts/OFL.txt`).

GlideLine is MIT licensed, copyright DCLN. See [LICENSE](LICENSE).
