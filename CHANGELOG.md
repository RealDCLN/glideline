# Changelog

## Unreleased

Documentation and installation improvements. No change to the mod itself or its
defaults.

- Added a one-click Windows installer (`Install-GlideLine.cmd` and
  `tools/Install-GlideLine.ps1`). It finds the runner folder (including VODKA's
  saved path), installs the minimum VISE runtime from the official release with
  SHA-256 verification (core, profiles and `vise-luau.asi` only), copies
  GlideLine's script and font, backs up replaced files, and never touches game
  files or saves.
- The installer trims VISE's optional trainer/menu, mouse-keyboard, texture, VFS,
  locale, example script, library and tool files from a fresh install. Pass
  `-KeepViseExtras` to keep the full stock bundle.
- Rewrote and shortened the README and `docs/install.md` around the minimal
  install: automatic installer, exact minimum file list, verifying `vise.log`,
  toggling from the VODKA Mods tab or other runners, updating, uninstalling and
  troubleshooting.
- Updated the development guide to use generic placeholders instead of
  machine-specific paths, removed references to local-only helper tools, and updated
  the release packaging list to include the installer and player docs.
- Updated the PortWatch submission draft's install steps to mention the minimal
  installer.

## 1.0.1

Hardening. No change to how the glide feels.

- Every optional VISE surface is checked before it is used: the key/value store,
  the input layer, the UI bridges and the native bridge. A build that is missing
  one now runs on defaults with a line in the log, instead of the whole script
  failing to load and doing nothing with no explanation.
- The load line reports the VISE version, ABI, platform and which parts are
  available, so a bug report carries its own context.
- The first tick after the native bridge comes up resolves the ten natives the
  glide is built on and logs any that are missing. That is what an unsupported
  game build looks like, and it used to look like a mod that silently did nothing.
- The HUD font either loads or says why it fell back.

## 1.0.0

First release.

- GTA-V-style glide for bicycles and motorcycles on GTA VI build 1.0.2.1 through VISE.
- Lift needs speed as well as angle: nothing below 8 m/s (29 km/h), full lift at
  24 m/s (85 km/h).
- Two angle bands: a 12 degree fly window around 30 degrees nose-up where the bike
  climbs, and a 28 degree glide window around it where it still glides and sinks
  slowly. Past the glide window the mod lets go and the game drops you.
- HUD in the top right with pitch, angle error, lift and glide, plus a glide timer.
- Overlay settings window with every value as a live slider, saved between sessions.
- Larger HUD text through a bundled font, with a fall back to the overlay font if
  the ttf is missing.
- Gravity is restored on landing, on foot, on vehicle change, on disable and on
  script unload, so a glide can never leave a vehicle with gravity switched off.

## 0.9.0

- Speed now matters as much as angle. The old engage threshold was 6 m/s and lift
  barely changed above it, so any speed worked and the angle was everything. Lift
  now ramps from nothing at Min speed (8 m/s) to 100% at Full lift at (24 m/s), and
  below Min speed the angle does nothing at all.
- The angle is no longer all or nothing. There are two bands now: a narrow Fly
  window (12 degrees) where you climb, and a wide Glide window (28 degrees) where
  you keep gliding and sink slowly. Being a few degrees off costs you lift instead
  of switching the mod off, and it takes 28 degrees of error to drop out.
- The HUD and menu show lift and glide separately, plus the speed factor, so you
  can see which of the two you are missing.

## 0.8.0

- Sweet spot set from a real measurement instead of a guess. The log from a live
  session shows the bike settling at 26 to 36 degrees nose-up while a glide is
  holding, so the perfect pitch is now 30 degrees with a 13 degree window, i.e.
  17 to 43 degrees.
- Fixed: the glide used to stay engaged well past the window, holding the bike up
  at about 0.6 m/s (a slow hover) even with the nose 20 degrees outside the sweet
  spot. The release band was 1.5x the window; it is now 1.05x, so leaving the
  window actually drops you the way the game would.
- Documented that the VISE overlay (the HUD and the tuning window) is toggled with
  Insert and has to be enabled in vise.ini.

## 0.7.0

- Moved the sweet spot down to 28 degrees and widened the band to plus or minus
  14, so 14 to 42 degrees of nose-up all flies. The previous 37 plus or minus 7 was
  a guess at how far the bike pitches, and on bikes that never reach it the mod
  simply never engaged.
- The HUD now shows the bike's pitch, how far it is from the sweet spot and the
  support it is getting, all the time you are on a bike, so the angle is no longer
  something you have to infer.
- The log records the peak nose-up angle of every airtime, and the menu shows it,
  so the sweet spot can be set from a real measurement instead of a guess.
- Slightly stronger lift (3.0 m/s) and weaker sink (0.6 m/s), and the engage hold
  is down to 0.08 s.

## 0.6.0

- Fixed: an imperfect glide fell faster than the vanilla game. While a glide runs
  the vehicle's own gravity is off, so the only downward pull is this script, and
  it was easing you down faster than gravity would have. Descent is now capped at
  the game's own gravity, so a bad glide can never be worse than not having the mod.
- Fixed: the angle window was effectively unhittable. It was measured in the
  forward vector's vertical component with a parabolic fall-off, which left about
  four degrees of usable band and a spike to aim at. It is now measured in degrees,
  defaults to 37 degrees plus or minus 7, and the response is cubed so the top of
  the band is a plateau instead of a peak.
- The pitch now has to be right for a tenth of a second before a glide starts, so
  rotating through the window on the way up a jump cannot engage it early.
- Sliders are now Perfect pitch (degrees) and Window (degrees).

## 0.5.0

- Reworked lift so that it peaks at one angle instead of growing with lean. Before,
  leaning further back always flew better; now there is a sweet spot about 37
  degrees nose-up, a shallow band either side of it, and nothing outside the band.
- Lean past the window now drops you out of the glide and you fall normally, which
  is what the original trick did.
- Engage and release use slightly different bands so holding a good angle does not
  flicker in and out.
- Replaced the Min lean slider with Perfect lean and Window, and the HUD, menu and
  log now report your angle, how far off the sweet spot you are, and the support
  you are getting.

## 0.4.2

- Fixed: the glide travelled backwards, climbing towards the bike's nose instead of
  carrying on the way you were going. Once the bike pitches past vertical its
  flattened forward vector flips, and the steering term followed it: the mod
  decelerated you through zero and then accelerated you the other way. Steering
  now only nudges a glide that is already heading roughly the way the bike points,
  so the thrust can slow a glide but can never reverse it.

## 0.4.1

- Fixed: the mod could silently start switched off. The on/off state was restored
  from storage, so one F9 press in an earlier session left it doing nothing on
  every launch after that. It now always starts armed.
- The hotkey is ignored for the first half second after load, so a key read at
  startup cannot toggle the mod on its own.
- The HUD now reads `DISABLED - F9` instead of a bare `OFF`, and the load line
  reports whether the mod came up armed.
- Stopped printing the raw vehicle handle into the log, which came out as garbage
  characters.

## 0.4.0

- Fixed: the glide still went far too vertical. Vertical speed is no longer built
  out of a thrust vector pointed along the bike, which made a raised nose into a
  straight climb. It now eases toward a small target climb rate, so the most you
  get is a shallow ascent at full lean and full speed, and the trajectory stays
  flat.
- Horizontal travel is driven by the bike's heading alone, with momentum kept
  intact, so steering the bike still steers the glide without feeding the climb.
- Added a ramp-up: the glide builds strength over about a second instead of
  snapping on.
- Replaced the Gravity slider with Max climb, Sink and Response, and added
  Ramp-up.

## 0.3.0

- Fixed: the glide climbed straight up instead of travelling forward. Horizontal
  drag was bleeding off all the forward speed the bike arrived with, so once the
  nose was up nothing was left to move forward with. Velocity is now only ever
  added to, never damped, unless you are over the cruise speed.
- Added a cruise speed: above it, the extra speed bleeds off gently instead of
  building without limit.
- Lowered max climb to 8 m/s so a raised nose cannot turn into a rocket.

## 0.2.0

- Rewrote the glide physics. Thrust now goes along the bike's own axis, the way
  the drive force does on the ground, so the direction you travel is the angle of
  the bike. Pitch up and the push points up; level out and you fall. Nothing is
  driven by stick input.
- Replaced the lift / sink / agility sliders with thrust, gravity and speed limits.
- Lean is no longer converted into a scripted vertical speed.

## 0.1.1

- Fixed: leaning back hard killed your forward speed instead of carrying it.
- Engage now requires the game to report the bike as airborne, so a wheelie on the
  ground can no longer trigger it.
- Added a `Log state to vise.log` option; it dumps speed, lean, altitude and
  vertical speed at 4 Hz while gliding.

## 0.1.0

- First version. Bike glide for bicycles and motorcycles on GTA VI 1.0.2.1.
- F9 toggle, HUD badge, overlay menu with live sliders, saved settings.
- Gravity is restored when you land, swap vehicle, disable the mod or unload the script.
