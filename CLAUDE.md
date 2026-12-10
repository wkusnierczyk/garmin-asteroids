# garmin-asteroids

An arcade game for round Garmin watches: a Connect IQ **device app** in Monkey C, with a free Lite
edition, a paid Premium edition and a development build. Working title "Wrist Asteroids"; the product
name is still open and must not contain "Asteroids" (Atari trademark).

This file holds only what is specific to this repository. The family rules are in
`~/dev/garmin/CLAUDE.md`.

## Read first

1. `design/DESIGN.md`, in full, before any work. It governs the game: behaviour, constants, editions,
   the repository split. Its constants are authoritative.
2. The garmin-playbook (`~/dev/garmin/playbook`, wkusnierczyk/garmin-playbook): it governs how the
   app is built, tested, run in CI, tracked and released. Start from `new-face.md` and follow its
   pointers into `reference/` as each step comes up. Its watch-face-only material (always-on scenes,
   burn-in, the font scaler, frozen-clock captures, `garmin-<name>-time` naming) does not apply.
3. Where the two conflict, `design/DESIGN.md` §17.7 lists the deliberate departures. Anything else
   that conflicts: ask the owner, do not pick.

## Before the first commit

Ask the owner the questions in `design/DESIGN.md` §20.1, in one round, and record the answers in the
design. Do not invent a product name, a default `DEVICE` or a display-type policy.

## Rules specific to this repository

- **This repository is public and holds every edition** (§17.5), Premium included. No secret goes
  into it: the developer key lives only in the `release` environment.
- **Editions (§17.1, §17.2).** Premium code lives under `premium/`, development code under `dev/`.
  Every edition-specific choice goes through the `Edition` module, so the development build's switch
  reaches it; no `(:premium)` or `(:dev)` member in shared files.
- **`make build` builds the development build.** Lite and Premium only with an explicit
  `EDITION=lite` or `EDITION=premium`.
- **CI runs on GitHub-hosted runners** (§17.4). Self-hosted runners are for private repositories
  only; never point a workflow of this public repository at one.
- **The simulator is the behavioural reference.** `design/simulator/wrist-asteroids.html` (published at
  https://claude.ai/artifact/BQ87RViffBSD9gAHwnt752). Goldens come from it via `make golden` (§18.2).
  When the design changes a behaviour, change the simulator in the same PR and regenerate the goldens.
- **Originality (§15.5) is a requirement.** No "Asteroids" in any name, string, icon or store text; the
  ship polygon in the simulator is a placeholder to replace before M2; never reproduce the original's
  sounds, saucers, rock shapes or artwork.
- **Lite is frozen once Premium exists:** defect fixes only, features go to Premium.
- **Keep `design/DESIGN.md` in step** with every change of behaviour, constant or structure, in the
  same PR, and bump its version line. Keep its `##` headings free of colons, slashes and dashes
  (anchor links), and keep the two trailing spaces on its metadata lines.
- **Keep the playbook current**: anything generic learned here (a Connect IQ fact, a device-app
  difference from faces) goes into the playbook in the same change, as its README says.
- **Device facts are measured, not assumed.** Input event sequences, chords, timer jitter, frame
  cost and accelerometer axes come from the M0 probes (§18.3); record each as *(proved)* with SDK
  version and device.

## Before pushing

`make check` and `make test` (the owner's watch only in the simulator; other products are CI's).
