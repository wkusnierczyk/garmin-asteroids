# Changelog

A `v*` tag is a code release of the repository. Each edition's version is its own manifest's, and
every release carries both editions' bundles, so an edition that did not change keeps its version. A
version reaches its players when its bundle is uploaded to the Connect IQ store. Release headings
read `## X.Y.Z -- YYYY-MM-DD`, which the release tooling parses.

## Unreleased

- The name: Rockits.
- The game: a ship that turns in steps, fires and moves by kicks; rocks that drift in from the rim,
  split when shot and come back on the far side; waves that grow and get faster; three lives, a score
  and a best score.
- Premium: a shield and three other assists, rocks that bounce or split off each other, tilt
  steering, shaking the watch to restart a wave, and a setting for each, on the watch and on the
  phone.
- Lite shows Premium's settings in its menu, locked.
- The touch screen is off during a game, except with tilt steering; the shield goes up by itself.
- Layout A, Lite's and Premium's default: UP and START turn, DOWN fires, BACK kicks. Premium also
  has layouts B, C and D (UP and DOWN turn, START fires, BACK kicks), and each of the four is a
  preset whose buttons the player can change and reset, on the phone and on the watch.
- Premium: two control modes, each with settings of its own. Buttons: the layouts, whose buttons
  each turn left, turn right, thrust or fire. Tilt and tap: steering by tilt, fire by a tap, a button
  that levels tilt steering, taking the way the watch is held as level, and a button that fires; the
  other two buttons do nothing.
- Premium: *Nose up*, what tipping the watch towards you does in tilt and tap mode: brake, the
  default, or fire, as a held fire button does.
- *Reset best score* on the watch's Settings menu, in Lite and Premium, after a confirmation.
- A long UP opens the menu on the title and game-over screens too, with *Settings*, *About* and
  *Quit*, so neither needs a game; a reset of the best score there makes it 0.
- *About* is in the menu a long UP opens on every screen, in a game too, and no longer in
  Settings, since it is no setting.
- Every round watch with five buttons and Connect IQ 5.2 or newer: 51 products, 32 AMOLED and 19
  with a 64-colour MIP screen (`docs/devices.md`).
- A development build with both editions, a switch between them, and instruments.
- A product page, the game's site: https://wkusnierczyk.github.io/garmin-rockits/.
- Premium: *Auto mode*; the assists act only while it is on, and keep their own settings while it
  is off.
- The watch's Settings menu hides the rows that cannot act and brings them back in their place: the
  assists with *Auto mode* off, the shield's recharge and bounce with no shield (recharge with a
  permanent one too), *Thrust* and *Kick fires* in tilt and tap mode. *Shot range* reads
  `0.5 × radius` to `2 × radius`.
- Premium: *Fire*, single or continuous. *Single*, the default, is a shot a press and a hold keeps
  firing; *Continuous*: a press on the fire button switches continuous fire on and the next press off,
  so that firing needs no hold (on some watches a long START opens the watch's own controls). Lite
  fires single.
- Premium: a layout always has each action on exactly one button, so none is without fire. On the
  watch, giving a button an action swaps it with the button that had it; set on the phone, the
  button changed keeps its action and the other takes the one left free.
- Premium: tilt and tap mode's level and fire buttons swap, as a layout's buttons do. Each offers all
  four buttons on the watch, and giving one the other's button swaps them; set to the same button on
  the phone, the one changed keeps it and the other takes the button it had.
- Premium: the shield is *Auto-shield*, the fourth assist under *Auto mode*, after auto-shoot,
  auto-rotate and auto-thrust, with *Shield recharge* and *Shield bounce* under it: *Auto mode* off
  means no shield. *Auto mode* is on as it comes, with *Auto-shield* at 2 s and the other three
  assists off, so that Premium plays as before. Lite shows *Auto mode* on and the four assists off,
  locked.
- Waves start at one large rock and add one a wave, up to eight. The game times its own frames: when
  the clamp on a frame's step cost a wave more than 2 % of its time, the next wave gets no more rocks
  than it, and over 5 % one fewer, so a watch that cannot keep up stops adding rocks where it still
  keeps the game at real time. Every edition; the development build's *Instruments* show the cap.
