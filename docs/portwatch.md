# PortWatch submission

Everything the submission form asks for, ready to paste.

**Status: not submitted yet.** The repo and release exist (latest v1.0.1); the user
asked to hold off on PortWatch for now. Before submitting, refresh the version tag
below to the latest release, and add gallery screenshots captured in gameplay.
Banner and icon URLs point at `assets/banner.png` and `assets/icon.png` on
raw.githubusercontent.com.

| Field | Value |
| --- | --- |
| Name | GlideLine |
| Category | Fun |
| Repository | https://github.com/RealDCLN/glideline |
| Version tag | v1.0.1 |
| Licence | MIT |
| Tested ports | vodka (Windows), build 1.0.2.1 |
| Release URL | https://github.com/RealDCLN/glideline/releases/tag/v1.0.1 |

## Short summary (220 max)

GTA V's bike glide, back. Lean a bicycle or motorbike back in the air at the right
angle with speed on and it carries you. Speed-gated, two angle bands, live tuning
window, no game files touched.

## Description (Markdown, 8000 max)

**GlideLine** brings the GTA V bike glide to GTA VI: get a bicycle or a motorcycle
airborne, lean it back at the right angle with speed on, and it stops falling like a
brick and starts carrying you.

In GTA V this was a glitch. Rockstar patched it, players complained, and it came back.
GTA VI has its own version of it, but it takes two characters and a helicopter to set
up. GlideLine makes it a thing you can just do.

### How it works

The mod reads the bike's forward vector, speed, altitude and airborne state through
VISE natives and drives the vehicle's vertical velocity while you are in the air. It
does not patch memory, handling data or archives, so it is not version fragile beyond
what VISE itself is.

### Speed first

Below about 29 km/h the angle does nothing at all. Lift builds with speed and reaches
full strength at about 85 km/h. A slow bike floats; a fast one climbs. Pulling back at
walking pace will not save you.

### Two angle bands

- Within **12 degrees** of 30 degrees nose-up you climb, peaking exactly on the sweet
  spot.
- Within **28 degrees** you are still gliding: momentum kept, sinking slowly.
- Past 28 degrees the mod lets go and the game drops you the way it normally would.

Being a few degrees off costs you lift instead of switching the trick off. Getting it
exactly right is hard, which is the point.

### Features

- Bicycles and motorcycles, including custom models.
- HUD in the top right: pitch, angle error, lift, glide, glide timer.
- Overlay settings window (Insert) with live sliders for every value, saved between
  sessions.
- Momentum is never taken away and gravity is always restored on landing, on foot, on
  vehicle change, on disable and on script unload.

### Controls

| Input | Action |
| --- | --- |
| F9 | Toggle GlideLine on/off |
| Insert | VISE overlay: HUD and tuning |
| Lean back + throttle | The glide |

### Requirements

- GTA VI on PC, build 1.0.2.1, story mode only
- VISE 0.4.0 or newer
- Single player. Do not use this online.

### Install

Install [VISE](https://github.com/letilav0/VISE/releases) 0.4.0 or newer into the
folder that holds the executable you launch the game with. Then copy the release's
`scripts` folder into that same folder (or run the included `Install-GlideLine.cmd`,
which installs only the minimum VISE files GlideLine needs, drops VISE's optional
trainer/plugins/examples, and copies the script and font for you). No game files or
saves are touched.

### Notes

The default numbers come from measurement, not guesswork: the log from a live session
showed a bike settling at 26 to 36 degrees nose-up while a glide was holding, which is
where the 30 degree sweet spot and the two window widths come from. Every value is a
slider, and `docs/tuning.md` explains what to change when it feels wrong.

No game files, no assets, no binaries. MIT licensed.
