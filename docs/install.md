# Install

GlideLine needs VISE and nothing else: no archive edits, no game file changes, no
handling data.

## 1. VISE

Install VISE 0.4.0 or newer into the folder that holds the executable you launch the
game with (`vodka.exe`, `VIctory.exe`, `larp.exe`, `foxhound.exe` and so on). The VISE
release ships `Install-VISE.cmd` and `tools/vise-manage`, either works.

You should end up with `vise_core.dll`, `xinput1_4.dll`, `plugins/`, `profiles/` and
`scripts/` next to that executable.

Check the install before going further:

    python tools/vise-manage.py doctor --target "<runner folder>"

## 2. GlideLine

Copy the release's `scripts` folder over the runner's own `scripts` folder:

    <runner folder>/scripts/glideline.luau
    <runner folder>/scripts/fonts/Rajdhani-SemiBold.ttf
    <runner folder>/scripts/fonts/OFL.txt

Do not put it in `scripts/lib/`, that folder is for `require()` modules. The font is
optional; the HUD just gets smaller without it.

## 3. Start the game

Launch normally, then check `<runner folder>/vise.log` for:

    [glideline] loaded v1.0.0 on VISE 0.2.0 (natives=true, armed=true, gravity_off_value=false)

If `natives=false`, VISE found the runner but not the game image. That usually means
the build is not 1.0.2.1, or VISE was installed next to the wrong executable.

## 4. Check it works

Get on a bicycle or motorcycle, build some speed (80 km/h or more on a motorbike),
pull back as you leave the ground and keep the throttle on. The HUD in the top right
turns green and says `GLIDING` with a timer.

Press Insert at any time for the overlay: the GlideLine window has the status, the
HUD toggle and every tuning slider.

## Editing live

VISE reloads the script about a quarter of a second after you save it, so you can keep
`glideline.luau` open and iterate while the game runs. Settings changed in the overlay
are stored in `scripts/.data/glideline.json` and survive both reloads and restarts.

## Uninstall

Delete `scripts/glideline.luau` and `scripts/fonts/Rajdhani-SemiBold.ttf`. Your
settings file in `scripts/.data/` can go too. Nothing else is modified.
