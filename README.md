# Rockits

A rock-shooting arcade game for round Garmin watches.

A Connect IQ device app: vector lines on black, 20 frames a second, played on the watch's five
buttons.

See it on [the game's site](https://wkusnierczyk.github.io/garmin-rockits/). It is coming to the
Connect IQ store in two editions, the free Lite and the paid Premium (see [Editions](#editions)); the
links to both listings follow here once they are published. What changes between releases is in
[`CHANGELOG.md`](CHANGELOG.md).
<!-- STORE: once published, link both listings, as Heartrate Time's README does: "get it from the
Connect IQ store in two editions: the free [Lite](https://apps.garmin.com/apps/LITE-APP-ID) and the
paid [Premium](https://apps.garmin.com/apps/PREMIUM-APP-ID)". -->

Your ship sits in the middle of the screen. Rocks drift in from the rim and split when you hit them.
Whatever leaves the screen comes back on the opposite side, your bullets included. The first wave
brings one large rock, and each wave after it one more, up to eight, and faster ones until the fifth.
The game times its own frames: on a watch that cannot move more rocks in real time, the waves stop
growing where it still can.

| Button | Layout A (Lite, and Premium's default) | Layout B (Premium) | Layout C (Premium) | Layout D (Premium) |
|:--|:--|:--|:--|:--|
| UP | turns anticlockwise; hold for the menu | thrust: a tap kicks the ship forward; hold for the menu | the same as in B | turns clockwise, a step a press; hold for the menu |
| START | turns clockwise, a step a press | turns clockwise, a step a press | fires; hold to keep firing | the same as in C |
| DOWN | fires; hold to keep firing | turns anticlockwise; hold to keep turning | the same as in B | the same as in B |
| BACK | thrust: kicks the ship forward | fires; hold to keep firing | turns clockwise; hold to keep turning | the same as in A |

In Premium each layout is a preset: any of its buttons can be changed to *Turn left*, *Turn right*,
*Thrust* or *Fire*, on the phone or on the watch, and the preset reset to the table's. Each action is
always on exactly one button: on the watch, giving a button an action swaps it with the button that
had it. On the phone, a button set to another's action keeps it, and the other button takes the
action left free when the game next reads the settings. A long UP always opens the menu, so on UP a turn is a step a
press and fire has no autofire; a turn on START is a step a press too. Holds keep turning and firing
on DOWN and BACK.

Premium's *Fire* setting is how to keep firing without a hold. *Single*, the default and Lite's, is
the table's: a shot a press, and a hold keeps firing. *Continuous*: a press on the fire button, any
button that fires in any layout, switches continuous fire on, a shot at once and then one every
0.22 s; the next press switches it off. On UP it comes on when a short press is let go, so that a
long UP still opens the menu without firing. Pausing, losing the ship, a new game, a shake or a
change of settings switch it off too; a new wave does not. A tap of the screen in tilt and tap mode
stays a single shot.

The watch's own hot keys come before the game, and a game cannot turn them off. If holding DOWN or
START, or pressing two buttons together, does something else on your watch (Do Not Disturb, the
controls menu, the lock, the touch screen), turn that hot key off in the watch's settings while you
play: layout A's autofire needs a long DOWN that does nothing else, and those of layouts C and D a
long START; or, in Premium, set *Fire* to *Continuous*, which needs no hold. If DOWN and START
together lock your watch, turning with DOWN while firing with START in layouts C and D locks it too.
The touch screen is off during a game, except with Premium's tilt steering, which fires by a tap.

Premium has a second control mode, *Tilt and tap*: tilt the watch to turn, tip it away from you to
thrust and towards you to brake, and tap the screen to fire. *Nose up* can make tipping it towards
you fire instead, as a held fire button does, with no brake. The layout is not used then. One button
levels, START unless you choose another: a press takes the way you hold the watch now as level, so
that the ship keeps still there. One button fires, DOWN unless you choose another; hold it to keep
firing, except on UP; with *Fire* at *Continuous*, a press starts firing and the next stops it. The
two are never the same button: on the watch, giving one the other's button swaps them; on the phone,
the one set to the other's button keeps it, and the other takes the button it had when the game next
reads the settings. The other two do nothing, though a long UP still opens the menu. On the watch,
*Settings*, *Control mode* picks the mode, and the submenu under it (*Buttons* or *Tilt and tap*) has
that mode's settings.

Hold UP in a game to pause it: *Resume*, *Restart*, *Settings*, *About* and *Quit*. Hold UP on the
title or game-over screen for the menu there too: *Settings*, *About* and *Quit*, without starting a
game. BACK goes back to the screen. *About* shows the version and the build, from either menu.

The game keeps your best score on the watch, and shows it when a game is over. To start it over,
open the menu, *Settings*, *Reset best score*, and confirm. From the title or game-over screen the
best goes to 0; during a game, the game you paused to do it keeps its score, which becomes the best,
and raises it as you play on.

## Editions

**Lite** is the game. **Premium** adds *Auto mode* with four assists, a shield that goes up by itself
among them, rocks that bounce off each other, steering by tilt, shaking the watch for a new layout,
*Fire* (continuous fire, a press to start and one
to stop), and a setting for each of these and more. Both are built from this repository.

## Documentation

- [`design/DESIGN.md`](design/DESIGN.md): the design, which governs the game
- [`docs/development.md`](docs/development.md): building, testing, the checks and the instruments
- [`docs/how-it-works.md`](docs/how-it-works.md): how the game works inside, with the code's most interesting parts
- [`docs/devices.md`](docs/devices.md): the watches it runs on
- [`CHANGELOG.md`](CHANGELOG.md)

## Licence

[MIT](LICENSE).
