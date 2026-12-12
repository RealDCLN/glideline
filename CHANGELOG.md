# Changelog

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
