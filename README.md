# Rockits

A rock-shooting arcade game for round Garmin watches.

A Connect IQ device app: vector lines on black, 20 frames a second, played on the watch's five
buttons.

Your ship sits in the middle of the screen. Rocks drift in from the rim and split when you hit them.
Whatever leaves the screen comes back on the opposite side, your bullets included.

| Button | Does |
|:--|:--|
| START | turns clockwise |
| DOWN | turns anticlockwise |
| BACK | fires; hold to keep firing |
| UP | a short tap kicks the ship forward; hold for the menu |

The watch's own hot keys come before the game, and a game cannot turn them off. If holding DOWN or
START, or pressing two buttons together, does something else on your watch (Do Not Disturb, the
controls menu, the lock, the touch screen), turn that hot key off in the watch's settings while you
play: Premium's layout A fires on START, so its autofire needs a long START that opens nothing. The
touch screen is off during a game, except with Premium's tilt steering, which fires by a tap.

## Editions

**Lite** is the game. **Premium** adds a shield, rocks that bounce off each other, steering by tilt,
shaking the watch for a new layout, three assists, and a setting for each of these and more. Both are
built from this repository.

## Documentation

- [`design/DESIGN.md`](design/DESIGN.md): the design, which governs the game
- [`docs/development.md`](docs/development.md): building, testing, the checks and the instruments
- [`docs/devices.md`](docs/devices.md): the watches it runs on
- [`CHANGELOG.md`](CHANGELOG.md)

## Licence

[MIT](LICENSE).
