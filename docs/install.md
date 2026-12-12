# Install

GlideLine is a single Luau script. It needs VISE and nothing else: no archive
edits, no game file changes.

## 1. VISE

Install VISE 0.4.0 or newer into the folder that holds the executable you launch
the game with (`vodka.exe`, `VIctory.exe`, `larp.exe`, `foxhound.exe` and so on).
The VISE release ships `Install-VISE.cmd` and `tools/vise-manage`, either works.
You should end up with `vise_core.dll`, `xinput1_4.dll`, `plugins/`, `profiles/`
and `scripts/` next to that executable.

Check the install before going further:

```
python tools/vise-manage.py doctor --target "<runner folder>"
```

## 2. GlideLine

Copy `scripts/glideline.luau` into:

```
<runner folder>/scripts/glideline.luau
```

No other files are needed. Do not put it in `scripts/lib/`, that folder is for
`require()` modules.

## 3. Start the game

Launch normally. Then check `<runner folder>/vise.log` for:

```
[glideline] loaded v0.1.0 on VISE 0.4.0 (natives=true, gravity_off_value=false)
```

If `natives=false`, VISE found the runner but not the game image. That usually
means the build is not 1.0.2.1, or VISE was installed next to the wrong
executable.

## 4. Check it works

Get on a bicycle or motorcycle, build speed, pull back, and keep the throttle on.
The HUD badge on the right edge should switch to `GLIDING` and start counting
seconds. If it says `AIRBORNE` but never `GLIDING`, you are below the minimum
speed or lean, or too close to the ground: all three are adjustable in the menu.

## Editing live

VISE reloads the script when you save it (about a quarter of a second later), so
you can keep `glideline.luau` open and iterate while the game runs. Settings
changed from the menu are stored in `scripts/.data/glideline.json` and stay put
across reloads.

## Uninstall

Delete `scripts/glideline.luau`. Nothing else is modified.
