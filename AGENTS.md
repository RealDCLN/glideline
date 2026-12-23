# Agent and contributor notes

GlideLine is a single-file VISE Luau mod (GTA VI build 1.0.2.1, VISE 0.4.0+, ABI
1.1) that recreates the GTA V bike glide for bicycles and motorcycles. The mod
is `scripts/glideline.luau`; everything else is docs, assets and the HUD font.

Read [docs/development.md](docs/development.md) first. It covers:

- how VISE loads the script and how to run the offline load check and in-game
  hot-reload dev loop,
- the per-tick flow, native hashes/signatures and the physics equations,
- **why the code is shaped the way it is** (the lessons list) - read it before
  touching physics,
- the in-game testing checklist, release steps and publishing status.

Other docs: [docs/tuning.md](docs/tuning.md) (settings and tuning advice),
[docs/install.md](docs/install.md) (automatic and manual install, verify, toggle,
uninstall, troubleshooting), [docs/portwatch.md](docs/portwatch.md) (prepared, **not
yet submitted** - do not submit to PortWatch without the user's explicit go-ahead).

The one-click Windows installer is `Install-GlideLine.cmd` with
`tools/Install-GlideLine.ps1`. It installs a minimal VISE (core + `vise-luau.asi`)
and trims the optional VISE trainer, plugins, locales, example scripts, libraries and
tools from a fresh install unless `-KeepViseExtras` is passed. Keep it PowerShell 5.1
compatible, never touch game files or saves, and never include machine-specific paths
or personal data.

## Non-negotiable rules

- Attribution is **DCLN** (commits: `DCLN <RealDCLN@users.noreply.github.com>`).
  Never put the author's legal/personal name, a path into a user's home folder,
  other e-mails, or tokens into repo files; use `<runner folder>` and `%TEMP%` in
  docs.
- Never persist the `enabled` toggle. The mod must always start armed and ignore
  the hotkey for the first 0.5 s.
- Guard every optional VISE API (`vise.native`, `vise.storage`, `vise.ui.*`,
  `vise.input.pad_axis`, ...) with `type(...)`/`pcall`; an unguarded call kills
  the whole file at load.
- All physics is `dt`-based; the real tick rate is ~24 Hz even though 60 is
  configured.
- Horizontal velocity direction comes from current velocity, never rebuilt from
  the forward vector. Alignment to the bike heading only when `dot(dir, u) > 0.15`.
- Restore `SET_VEHICLE_GRAVITY(veh, not cfg.gravity_off_value)` on every release
  path and in `vise.on_unload`.
- Only `vise.native` calls with verified names/hashes; no memory patches, no
  archive/handling edits, no `APPLY_FORCE_TO_ENTITY`.
- User-facing versions only change with an explicit release decision: keep
  `VERSION` in sync with the script header, `CHANGELOG.md` and `docs/tuning.md`
  whenever defaults/model change. Current release: **v1.0.1**.
- Release zips must have forward-slash entry paths plus `SHA256SUMS.txt`, and the
  release sits inside the repo (see development.md "Release steps").
- Test after every edit: offline harness `loaded` line, then in-game checklist.