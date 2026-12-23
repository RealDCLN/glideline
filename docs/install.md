# Install

GlideLine needs VISE and nothing else: no archive or game file edits. This is the
short version. The automatic installer is recommended.

## Automatic install (Windows)

1. Close the game and launcher.
2. Download this repository (**Code -> Download ZIP**) and extract it.
3. Double-click **`Install-GlideLine.cmd`**.
4. If it finds your runner folder, press Enter. Otherwise paste the path to the
   folder that contains `vodka.exe` (or `larp.exe`, `victory.exe`, ...).
5. Start the game normally.

The installer:

- Checks that no runner or the game is running.
- Installs VISE if needed: downloads the latest official Windows bundle from
  [github.com/letilav0/VISE/releases](https://github.com/letilav0/VISE/releases),
  verifies its SHA-256 against `SHA256SUMS.txt`, and runs `Install-VISE.cmd /install`.
- Trims VISE down to only what GlideLine needs. It removes the optional VISE extras:
  `vise-menu.asi` (trainer), `vise-mnk.asi` (mouse/keyboard), `vise-textures.asi`,
  `vise-vfs.asi`, `plugins/locales`, `scripts/examples`, `scripts/lib`, and `tools`.
- Copies `scripts\glideline.luau`, `scripts\fonts\Rajdhani-SemiBold.ttf` and
  `scripts\fonts\OFL.txt`. Changed files are backed up beside the originals.
- Never touches game files or saves.

If VISE is already installed, the installer keeps it and only copies GlideLine's
files. Re-running the installer is safe.

### Resulting minimal install

```
<runner folder>/
  vise_core.dll
  xinput1_4.dll
  vise.ini
  ViceHook.dll                 (VISE's standard compatibility file)
  ViceHook.ini
  plugins/
    vise-luau.asi              only plugin needed for GlideLine
  profiles/
    1.0.2.1.json
    natives.1.0.2.1.json
  scripts/
    glideline.luau
    fonts/
      Rajdhani-SemiBold.ttf
      OFL.txt
```

The VISE trainer menu (F4/Insert), mouse/keyboard and texture/VFS plugins are not
required by GlideLine and are left out.

### Command-line options

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Install-GlideLine.ps1 -RunnerDir "<runner folder>"
```

| Option | Effect |
| --- | --- |
| `-RunnerDir "<folder>"` | Runner folder to install into; skips the prompt |
| `-ForceVise` | Reinstall or update VISE (fresh install is trimmed again) |
| `-SkipVise` | Only copy GlideLine's files |
| `-ViseBundle "<path>"` | Use a local VISE bundle ZIP or extracted folder instead of downloading |
| `-KeepViseExtras` | Keep VISE's optional trainer/plugins/examples instead of trimming them |

Built-in help:

```powershell
Get-Help .\tools\Install-GlideLine.ps1 -Detailed
```

If SmartScreen warns about the downloaded `.cmd`, choose **More info -> Run anyway**,
or run the PowerShell command above. The scripts are plain text and can be inspected.

## Manual install (minimum)

The "runner folder" is the folder containing the executable you launch the game with
(`vodka.exe`, `larp.exe`, `victory.exe`, ...), **not** the game folder containing
`game_scarlett_master.exe`.

1. Download the VISE Windows runner bundle from
   [github.com/letilav0/VISE/releases](https://github.com/letilav0/VISE/releases) and
   verify it against its `SHA256SUMS.txt`.
2. Copy only these VISE files into the runner folder:

   ```
   vise_core.dll
   xinput1_4.dll
   vise.ini
   profiles/1.0.2.1.json
   profiles/natives.1.0.2.1.json
   plugins/vise-luau.asi
   ```

   In `vise.ini`, keep `enable_overlay = true` and `enable_luau_watch = true` under
   `[vise]`. (Running VISE's own `Install-VISE.cmd` also works, but it adds optional
   plugins and example scripts you do not need for GlideLine; the list is in the
   automatic install section above.)
3. Copy GlideLine's files into the runner folder:

   ```
   scripts/glideline.luau
   scripts/fonts/Rajdhani-SemiBold.ttf
   scripts/fonts/OFL.txt
   ```

   Do not put `glideline.luau` in `scripts\lib\`. The font is optional; without it the
   HUD uses the smaller overlay font.

## Verify

Launch the game normally. In `<runner folder>\vise.log` look for:

```
[glideline] loaded v1.0.1 on VISE ...
[glideline] all 10 required natives resolved
```

Then get on a bicycle or motorcycle, build speed (about 85 km/h or more), pull back as
you leave the ground and keep the throttle on. The top-right HUD turns green and says
`GLIDING`. Press **Insert** for the VISE overlay and GlideLine settings window.

## Turn on/off and update

- **VODKA launcher:** open **Mods**. Toggle **VISE** for the loader or
  **`glideline.luau`** for just GlideLine. Keep `vise-luau.asi` enabled. Close the
  game before switching.
- **Other runners:** rename `scripts\glideline.luau` to `glideline.luau.disabled`
  (or move it out) to disable it; rename it back to enable.
- **Update:** run `Install-GlideLine.cmd` again. Tuning settings in
  `scripts\.data\glideline.json` survive updates.

## Uninstall

Close the game. Delete `scripts\glideline.luau`, `scripts\fonts\Rajdhani-SemiBold.ttf`
and optionally `scripts\.data\glideline.json`. To remove VISE too, run
`Install-VISE.cmd /uninstall "<runner folder>"` from the VISE bundle or delete the VISE
files listed above. Other mods, plugins and saves are not touched.

## Troubleshooting

### `[glideline] loaded ... natives=false`

VISE found the runner but not the game image. Check the game build is 1.0.2.1 and VISE
is next to the executable you actually launch.

### `[glideline] missing natives: ...`

The game build moved a native GlideLine needs. Update VISE and GlideLine. The mod
stays loaded but inert rather than guessing.

### No HUD or settings window

Set `enable_overlay = true` under `[vise]` in `vise.ini` and restart the game. Without
it the glide still works and F9 still toggles it.

### Nothing happens in the air

Check the HUD readout: speed must be above about 29 km/h, the bike airborne and over
1.2 m up, and the nose angle within 28 degrees of 30 degrees nose-up. Hold it for
about 0.08 s to engage. See [tuning.md](tuning.md).

### F9 conflicts with another overlay

Some overlays default to F9 (for example VODKA's performance overlay). Change that
overlay's key, or use the HUD to see `DISABLED - F9`.

### Nothing loads at all

- `<runner folder>\vise.log` should exist. If not, VISE is not loading: check
  `xinput1_4.dll` and `vise_core.dll` are in the runner folder.
- `glideline.luau` must be directly in `<runner folder>\scripts\`, not in `scripts\lib\`
  and not named `.disabled` or `.off`.
- `plugins\vise-luau.asi` must be enabled. In VODKA's Mods tab, **VISE**,
  **`vise-luau.asi`** and **`glideline.luau`** should all be on.
- `Luau reload rejected` in `vise.log` means a syntax error; replace the file with a
  fresh copy.

### Runner files in use

Close the game and launcher before installing or updating. The installer reports which
process is still running. If files remain locked, restart Windows and try again.

### File blocked by Windows

If Windows marks the downloaded ZIP as blocked, right-click the ZIP or extracted file
-> **Properties** -> tick **Unblock** -> **Apply**. The `.cmd` already bypasses the
PowerShell execution policy for that one script.
