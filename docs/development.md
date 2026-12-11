# Development

`make help` lists every target and variable. What you need: the Connect IQ SDK, with the device
definitions of the products in `manifest.xml`; the developer key beside the repository, in
`../garmin-keys/developer_key`, or named with `DEV_KEY=`; Git LFS; Python 3.

## Build and run

| Command | Does |
|:--|:--|
| `make build` | the development build; `EDITION=lite` or `EDITION=premium` for a store one |
| `make run` | builds it and loads it into the simulator |
| `make sideload` | builds it for the watch on the USB cable and installs it (`brew install libmtp`) |
| `make export EDITION=lite` | the store bundle; refused while the product has no name |

## Test

| Command | Checks |
|:--|:--|
| `make test` | the unit tests, in the simulator; one run for each `EDITION` |
| `make check` | manifests, settings, tools and help; needs no SDK |
| `make check-lite` | Lite's release binary is the same without the other builds' files |
| `make check-store` | no store binary holds a string of the development build's |
| `make check-golden` | the golden values are what the browser simulator gives; needs Chrome |
| `make check-mip`, `make check-icons` | what is generated into `monkey.jungle` is current |

The golden tests play scripted games from `tools/make-golden.py` in the browser simulator and on the
watch's code, with the same random numbers, and compare places, speeds, scores, waves and shield
phases. When the design changes a behaviour, change `design/simulator/` with it and run `make golden`.

## How the code is laid out

`source/` is what both editions share and all of what Lite has. `premium/` and `dev/` are never in
Lite. What differs between the builds is behind the `Edition` module: each build compiles its own,
and it hands the game a shield, an autopilot and so on, or an empty one from `source/seams/`.
A shared file never has a `(:premium)` or `(:dev)` member: a choice made by `Edition` is one the
development build's switch can reach.

`source/Game.mc` is the game, one `update(dt)` at a time; it reads no clock and draws nothing.
`source/Render.mc` draws it and changes nothing.

## The instruments

The development build's pause menu has four more rows:

| Row | Does |
|:--|:--|
| Edition | switches between Lite and Premium, at once |
| Instruments | shows, over the game: the frame rate; the frames' times (median, 95th percentile, worst), memory and battery; the last button events, each with the milliseconds since the one before; the accelerometer, whose samples also go to the log while this page shows |
| Worst case | 32 rocks and 4 bullets, held there after every frame (rocks shot away come back, spent shots fire again) for nine minutes, the ship safe for ten |
| Clear figures | starts the figures again; until then they are kept across restarts |

The same goes to the log, `GARMIN/Apps/LOGS/WristGameDev.TXT` (and `.BAK`, what came before it), which `make sideload` creates.

### What to find out on the watch

These are the hardware probes of `design/DESIGN.md`, 18.3. Photograph the page for each.

1. *Input*: press each button briefly; hold UP until the menu opens; press START and DOWN together.
   Does every button give `press`, `release` and `key`, in which order, and does holding UP give
   `press` at once or only on release?
2. *Frames*: two minutes of play, then two of *Worst case*, clearing the figures in between.
3. *Sensor*, with the *Edition* row at Premium (Lite reads no wrist): lay the watch flat, then tilt it right, left, away and toward you: which number moves,
   and with which sign? Then, with *Shake restarts wave* on, shake it, read the swing, clear it,
   and do the same for a flick and for hard play. The log keeps only the last half minute or so of
   samples, so stop right after each. `new in N% of frames` says whether the accelerometer keeps up
   with tilt steering.
4. Play for five minutes without stopping: does the screen stay lit?
