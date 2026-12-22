# Install

GlideLine needs VISE and nothing else: no archive edits, no game file changes, no
handling data. This guide walks through the automatic installer, the manual install,
checking that it works, switching it on and off, updating, and uninstalling.

If you just want the shortest path:

1. Download the repository (or a release that includes the installer) and extract it.
2. Double-click **`Install-GlideLine.cmd`**.
3. Start the game and get on a bike.

The sections below explain each step and how to fix common problems.

## What you need

- Grand Theft Auto VI on PC, build **1.0.2.1** (story mode only)
- A runner that can load native VISE plugins, for example VODKA (`vodka.exe`),
  larp.exe, victory.exe, foxhound.exe and similar
- [VISE](https://github.com/letilav0/VISE/releases) **0.4.0 or newer**
  (the installer can download and install it for you)
- Windows x64

"Runner folder" means the folder that contains the executable you use to launch the
game, such as `vodka.exe`. It is **not** the game folder that contains
`game_scarlett_master.exe`.

For VODKA, the runner folder is shown in the launcher under
**Settings -> Launcher -> Folders**. The default VODKA install folder is
`%LOCALAPPDATA%\VODKA`.

## Option 1: Automatic installer (recommended)

The repository includes `Install-GlideLine.cmd` and `tools\Install-GlideLine.ps1`.

1. Close the game and your launcher.
2. Download this repository (**Code -> Download ZIP**) and extract it to any folder.
3. Double-click **`Install-GlideLine.cmd`**.
4. If the installer finds your runner folder, press Enter to use it. Otherwise paste
   the full path to the folder that contains `vodka.exe` (or your runner). You can drag
   the folder into the console window to paste its path.
5. Let it finish, then start the game normally.

What the installer does:

- Checks that no runner or the game is running.
- Looks for VODKA's saved runner folder and common install locations. If it cannot
  find one, it asks you for the runner folder.
- Installs **VISE** into that folder if VISE is not already present. It downloads the
  latest official Windows runner bundle from
  [github.com/letilav0/VISE/releases](https://github.com/letilav0/VISE/releases),
  verifies the ZIP against the release's `SHA256SUMS.txt`, and runs VISE's own
  `Install-VISE.cmd /install` installer.
- Copies `scripts\glideline.luau`, `scripts\fonts\Rajdhani-SemiBold.ttf` and
  `scripts\fonts\OFL.txt` into `<runner folder>\scripts\`.
- Backs up an existing script or font to `<name>.bak-<timestamp>` before replacing
  it. Running the installer again is safe and keeps files that are already current.
- Does not touch game files or saves.

If you already have VISE, the installer keeps it and only installs GlideLine's files.

### Command-line options

Run the PowerShell script directly:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1 -RunnerDir "<runner folder>"
```

| Option | Effect |
| --- | --- |
| `-RunnerDir "<folder>"` | Runner folder to install into; skips the folder prompt |
| `-ForceVise` | Reinstall or update VISE even if it is already present |
| `-SkipVise` | Skip the VISE check/install and only copy GlideLine's files |
| `-ViseBundle "<path>"` | Use a local VISE runner bundle ZIP or extracted folder instead of downloading |

For the built-in help:

```powershell
Get-Help .\tools\Install-GlideLine.ps1 -Detailed
```

If Windows SmartScreen warns about the downloaded script, use **More info -> Run
anyway**, or run the command-line version above from PowerShell. The scripts are plain
text and can be inspected before running.

Now continue with [Start the game and verify](#start-the-game-and-verify).

## Option 2: Manual install

Manual install is just two steps.

### 1. Install VISE

Install VISE 0.4.0 or newer into the runner folder. Download the Windows runner
bundle from [github.com/letilav0/VISE/releases](https://github.com/letilav0/VISE/releases)
and extract it to a temporary folder.

- Easiest: double-click `Install-VISE.cmd` in the extracted bundle and pick your
  runner folder.
- Or from a command prompt in the extracted bundle:

  ```
  Install-VISE.cmd /install "<runner folder>"
  ```

- If you prefer Python 3.8+, use its CLI:

  ```
  python tools\vise-manage.py install --target "<runner folder>"
  ```

Afterwards the runner folder should contain:

```
<runner folder>/
  vodka.exe (or larp.exe, victory.exe, ...)
  vise_core.dll
  xinput1_4.dll
  vise.ini
  plugins/
  profiles/
  scripts/
```

Optional check from the extracted VISE bundle:

```
python tools\vise-manage.py doctor --target "<runner folder>"
```

### 2. Copy GlideLine

Copy the release's `scripts` folder over the runner's own `scripts` folder. The result
should look like this:

```
<runner folder>/scripts/
  glideline.luau
  fonts/
    Rajdhani-SemiBold.ttf
    OFL.txt
```

Do not put `glideline.luau` in `scripts\lib\` - that folder is only for `require()`
modules. The font is optional; without it the HUD falls back to the overlay's own
font, which is smaller.

Now continue with the next section.

## Start the game and verify

Launch the game the way you normally do (for VODKA, through the VODKA launcher or
`vodka.exe`).

Open `<runner folder>\vise.log` and look for the GlideLine load line:

```
[glideline] loaded v1.0.1 on VISE ... platform windows (natives=true, storage=true, hud=true, menu=true, armed=true)
```

One tick later GlideLine checks the natives it needs and logs:

```
[glideline] all 10 required natives resolved
```

What the fields mean:

- `natives=false` means VISE found the runner but not the game image. Either the game
  build is not 1.0.2.1, or VISE is installed next to the wrong executable. Make sure
  VISE is in the same folder as the executable you actually launch.
- `missing natives: ...` means the game build has moved one of the natives GlideLine
  uses. The mod stays loaded but inert until VISE supports that build.
- `hud=false` or `menu=false` means the overlay bridge is not available. The glide
  still works; there is just no HUD readout or settings window.
- `missing` lines for the font are harmless. GlideLine falls back to the overlay font.

In game, get on a bicycle or motorcycle, build speed (about 85 km/h or more on a
motorbike), pull back as you leave the ground and keep the throttle on. The HUD in the
top right turns green and says `GLIDING` with a timer. Press **Insert** for the VISE
overlay; the GlideLine window has the status, HUD toggle and every tuning slider.

If `vise.log` has no `[glideline]` lines at all, check that `glideline.luau` is in
`<runner folder>\scripts\` and that `plugins\vise-luau.asi` is enabled.

## Turn it on or off

### From the VODKA launcher

Open the VODKA launcher -> **Mods**. VISE appears in its own section, separate from
**Native mods**:

- Use the **VISE** switch to turn VISE (and GlideLine) on or off.
- Use the **`glideline.luau`** row to toggle just GlideLine.
- Keep **`vise-luau.asi`** enabled; it is the plugin that runs `.luau` scripts.
- Close the game before switching. The change applies the next time you press Play.

If nothing shows up, press **Refresh** in the Mods tab. The default mods folder is
beside `vodka.exe` (`%LOCALAPPDATA%\VODKA` for a standard install).

### On other runners

Rename `<runner folder>\scripts\glideline.luau` to `glideline.luau.disabled` (or move
it out of `scripts\`) and restart the game. Rename it back to enable it. The VISE
Menu's **Luau Scripts** page can also enable or disable scripts live.

### In game

- **F9** turns GlideLine on or off for the current session. It starts enabled again on
  every launch.
- **Insert** opens the VISE overlay, including the GlideLine settings window.

## Updating GlideLine

- **Automatic installer:** run `Install-GlideLine.cmd` again. It keeps VISE and only
  replaces `glideline.luau` (and fonts) if they changed, backing up the old file.
- **Manual install:** replace `scripts\glideline.luau` and `scripts\fonts\` with the
  ones from the new release.

Your tuning sliders are saved in `scripts\.data\glideline.json` and survive updates.
Delete that file to reset all settings.

## Editing live (optional)

VISE reloads `glideline.luau` about a quarter of a second after you save it, so you
can keep the file open and iterate while the game runs. Settings changed in the
overlay survive both reloads and restarts.

## Uninstall

1. Close the game.
2. Delete `<runner folder>\scripts\glideline.luau` and
   `<runner folder>\scripts\fonts\Rajdhani-SemiBold.ttf`. `OFL.txt` and
   `scripts\.data\glideline.json` can go too.
3. If you want to remove VISE as well, run this from the extracted VISE bundle:

   ```
   Install-VISE.cmd /uninstall "<runner folder>"
   ```

   Or remove `xinput1_4.dll`, `vise_core.dll`, `vise.ini`, `plugins\`, `profiles\`,
   `scripts\`, `ViceHook.dll` and the VISE files. VISE's uninstaller only removes
   files it installed and leaves user files alone.

Other mods or scripts in `scripts\` and `plugins\` are not touched by removing
GlideLine.

## Troubleshooting

### `[glideline] loaded ... natives=false`

VISE found the runner but not the game image. Check that:

- the game build is 1.0.2.1;
- VISE is installed in the folder containing the executable you launch, not the
  game's folder and not a different copy of the runner;
- you launched through the runner VISE was installed into.

### `[glideline] missing natives: ...`

The game build has moved one of the natives GlideLine calls. GlideLine deliberately
stays inert rather than guessing. Update VISE and GlideLine to versions that support
your game build. The load line above it reports the VISE version and ABI.

### No HUD or settings window

Set `enable_overlay = true` under `[vise]` in `<runner folder>\vise.ini` and restart
the game. A fresh VISE install already enables this. Without the overlay the glide
still works and F9 still toggles it, but there is no readout or tuning window.

### The glide does not start

Check the HUD readout on a bike:

- speed must be above about 29 km/h (8 m/s);
- the bike must be airborne and at least 1.2 m above ground;
- the nose-up angle must be within the glide window around 30 degrees (28 degrees
  either side by default);
- hold the bike at a good angle for about 0.08 seconds before it engages.

If the angle is wrong, the HUD still shows `pitch` and `off` so you can see which way
you are off. See [tuning.md](tuning.md) for what each slider changes.

### F9 conflicts with another overlay

GlideLine uses F9 to toggle itself for the session. Some setup overlays also default
to F9 (for example VODKA's performance overlay). Change the other overlay's shortcut
in its settings, or use the HUD status to check whether GlideLine is enabled.

### Nothing loads at all

- Check `<runner folder>\vise.log` exists. If there is no log, VISE is not loaded:
  make sure `xinput1_4.dll` and `vise_core.dll` are in the runner folder.
- Check `glideline.luau` is directly inside `<runner folder>\scripts\`, not in
  `scripts\lib\` or another nested folder.
- Check the script is not named `glideline.luau.disabled`, `glideline.luau.off` or
  similar.
- Check `plugins\vise-luau.asi` is enabled (VODKA launcher Mods tab, or the VISE
  Menu's Luau Scripts page).
- If the file was edited and a syntax error appears in `vise.log` as
  `Luau reload rejected`, replace it with a fresh copy from the release.

### File blocked or script will not run

Windows may mark downloaded ZIPs as blocked. In File Explorer, right-click the ZIP
or the extracted file -> **Properties** -> tick **Unblock** -> **Apply**. The
`.cmd` installer already asks PowerShell to bypass the execution policy for that
single script; you can always run the `powershell -ExecutionPolicy Bypass -File ...`
command shown above instead.

### Runner files in use

Close the game and launcher before installing or updating. The installer reports
which process is still running. If files remain locked, restart Windows and try
again.
