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
| `make export EDITION=lite` | the store bundle, `export/Rockits-<version>.iq`; `EDITION=premium` for Premium's |

## Test

| Command | Checks |
|:--|:--|
| `make test` | the unit tests, in the simulator; one run for each `EDITION` |
| `make check` | manifests, settings, the snippets [`how-it-works.md`](how-it-works.md) quotes, tools (the release check's refusals among them) and help; needs no SDK |
| `make check-lite` | Lite's release binary is the same without the other builds' files |
| `make check-store` | no store binary holds a string of the development build's, nor Lite one of Premium's |
| `make check-bundle BUNDLE=export/Rockits-<version>.iq` | the same in a bundle `make export` wrote, and that its name and id are its edition's |
| `make check-release VERSION=x.y.z` | a tag `vx.y.z` would be accepted: [Releases](#releases) |
| `make check-golden` | the golden values are what the browser simulator gives; needs Chrome |
| `make check-mip`, `make check-icons` | what is generated into `monkey.jungle` is current |
| `make gate` | the worst-case frame runs on the weakest product listed within 75 % of its watchdog and memory; in the tester container only (CI) |
| `make check-device-table` | the list of watches in `docs/devices.md` is the manifest's, from the device definitions |

The golden tests play scripted games from `tools/make-golden.py` in the browser simulator and on the
watch's code, with the same random numbers, and compare places, speeds, scores, waves and shield
phases. When the design changes a behaviour, change `design/simulator/` with it and run `make golden`.

## Store images

Each edition's store listing has its texts and images in `store/<edition>/`: `description.txt`,
`whats-new-<version>.txt`, and in `graphics/` the gallery, the raw capture, the hero and the cover.

| Command | Writes |
|:--|:--|
| `make graphics` | the gallery, `<App>1.png` to `<App>4.png` (the watch at 200 px wide), `<App>Capture.png` (the screen) and a draft hero, `<App>Hero-draft.png` (1440 × 720) and its 900 × 450 copy, for each edition |
| `make preview` | the same scenes at full size, on a contact sheet in `.dev/scratchpad/preview/` |
| `make icons` | the launcher icons and the store covers, `<App>Cover.png` (500 × 500); `make check-icons` checks them |

`<App>` is `Rockits` or `RockitsPremium`. The captures are scenes the game draws in the Connect IQ
simulator, run in a container (Docker, and the tester image CI uses): each is set up once from a
fixed seed and never stepped, so the same scene gives the same picture (`tools/make-graphics.py`).
Run `make graphics` again whenever what the game draws changes; nothing reports the images stale.
The hero's placement is random: look at the draft, run again if it is poor, and adopt a good one as
`<App>Hero.png` and `<App>Hero-small.png`, names no run overwrites.

## Releases

A `v*` tag is a release of the repository: one tag, one draft GitHub release, one `CHANGELOG.md`
section (`design/DESIGN.md`, 17.6). Each edition's version is the one in its manifest, `manifest.xml`
for Lite and `manifest-premium.xml` for Premium. Every release carries a bundle of each,
`Rockits-<version>.iq` and `RockitsPremium-<version>.iq`, each at its own manifest's version; an
edition that gets no new version is carried over at its earlier one. The development build is never
released.

Every release goes through a release branch `dev-<version>`. Its last PR, `[DOCS] Release as X.Y.Z`,
sets the version of each edition that gets one, adds the `CHANGELOG.md` section headed
`## X.Y.Z -- YYYY-MM-DD` (two hyphens, and the date the tag is pushed), and each of those editions'
*What's New*, `store/lite/whats-new-<version>.txt` and `store/premium/whats-new-<version>.txt`. Every
release also needs both store descriptions, `store/lite/description.txt` and
`store/premium/description.txt`, in plain text, since the store renders no Markdown. Before tagging:

```sh
make check-release VERSION=X.Y.Z
```

It refuses, naming everything that is missing, unless neither manifest is ahead of `X.Y.Z`,
`CHANGELOG.md` has a dated, non-empty section for it, and the store texts are there. A *What's New* for
`X.Y.Z` in an edition whose manifest is not at it is refused too, as a forgotten bump. Otherwise it
prints the release's notes, which end with both bundles, each marked a new version or carried over.
`make check` tests those refusals in made-up trees (`make test-release`). Then, once `main` has been
fast-forwarded to the release branch:

```sh
git switch main && git pull --ff-only
git log -1 --oneline                # the release PR's commit
make check-release VERSION=X.Y.Z    # and the CHANGELOG.md heading's date is today's
git tag -s vX.Y.Z -m X.Y.Z
git rev-parse 'vX.Y.Z^{commit}'     # that same commit
git push origin vX.Y.Z              # only now: the push starts the signed release
```

The push runs [`.github/workflows/release.yml`](../.github/workflows/release.yml):

| Job | What it does |
|:--|:--|
| `version check` | refuses a tag that is not on `main`, then runs the check above, with no SDK, and writes the notes |
| `signed bundle` | `make export` for Lite and for Premium in the CI image, signed with the developer key; each bundle's name is checked against its manifest's version and its build stamp against the version and the tagged commit; then `make check-bundle` opens it and searches it for anything of the development build, and Lite's for Premium |
| `draft release` | checks that the bundles are exactly the editions', one each at its manifest's version, then a **draft** release for the tag, with that `CHANGELOG.md` section as its notes and both bundles attached |

`build.yml` exports both bundles and runs `make check-bundle` on every push too, with a key made for
the run, so that a tag is never the first time they run.

Nothing is uploaded to the store: publishing the draft and uploading the bundles are done by hand,
each edition's to its own listing, and only an edition with a new version is uploaded. The store
publishes on upload, and its version field is free text: type that edition's manifest's version
exactly and paste its *What's New*.

The developer key is a secret of the `release` environment, `DEVELOPER_KEY`: the DER key
(`developer_key`, not the PEM), base64-encoded. It is never a repository secret. The environment's
only deployment rule admits `v*` tags, so GitHub refuses the secret to a job on any other ref, whatever
workflow asks. Set up once, before the first tag, from the main checkout or a worktree (the key is
beside the main checkout):

```sh
gh api -X PUT repos/wkusnierczyk/garmin-rockits/environments/release --input - <<'JSON'
{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
gh api -X POST repos/wkusnierczyk/garmin-rockits/environments/release/deployment-branch-policies --input - <<'JSON'
{"name": "v*", "type": "tag"}
JSON
key="$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/../garmin-keys/developer_key"
base64 < "$key" | gh secret set DEVELOPER_KEY --env release
gh api repos/wkusnierczyk/garmin-rockits/environments/release/deployment-branch-policies \
  --jq '.branch_policies[] | .type + " " + .name'   # exactly one line: tag v*
gh secret list --env release   # names DEVELOPER_KEY
gh secret list                 # stays empty
```

Who can push a `v*` tag can sign a release. The workflow's check that the tag is on `main` guards
against a mistake, not against intent. With one account able to push, that is enough. Before adding a
collaborator, add either or both: a **required reviewer** on the `release` environment (*Settings*,
*Environments*, `release`), or a **tag ruleset** restricting who may create `v*` tags (*Settings*,
*Rules*, *Rulesets*).

## How the code is laid out

`source/` is what both editions share and all of what Lite has. `premium/` and `dev/` are never in
Lite. What differs between the builds is behind the `Edition` module: each build compiles its own,
and it hands the game a shield, an autopilot and so on, or an empty one from `source/seams/`.
A shared file never has a `(:premium)` or `(:dev)` member: a choice made by `Edition` is one the
development build's switch can reach.

`source/Game.mc` is the game, one `update(dt)` at a time; it reads no clock and draws nothing.
`source/Render.mc` draws it and changes nothing. [`how-it-works.md`](how-it-works.md) walks through the
code, with snippets of its most interesting parts.

Each snippet there is marked with the file it is quoted from (`<!-- snippet: source/Game.mc -->`), and
`make check-snippets` fails when a snippet is no longer in its file, verbatim: copy it again from the
file when the code changes, or pick another part. It also fails on a block of code with no marker;
a diagram or a formula goes in a plain, `text` or `mermaid` block, which needs none.

## The instruments

The development build's pause menu has four more rows:

| Row | Does |
|:--|:--|
| Edition | switches between Lite and Premium, at once |
| Instruments | shows, over the game: the frame rate and the waves' cap; the frames' times (median, 95th percentile, worst), memory, battery, and the waves' cap with the share of the last wave's time the clamp lost (`design/DESIGN.md`, 8.4); the last button events, each with the milliseconds since the one before; the accelerometer, whose samples also go to the log while this page shows |
| Worst case | 32 rocks and 4 bullets, held there after every frame (rocks shot away come back, spent shots fire again) for nine minutes, the ship safe for ten |
| Clear figures | starts the figures again; until then they are kept across restarts |

The same goes to the log, `GARMIN/Apps/LOGS/RockitsDev.TXT` (and `.BAK`, what came before it), which `make sideload` creates.

### What to find out on the watch

These are the hardware probes of `design/DESIGN.md`, 18.3. Photograph the page for each.

1. *Input*: press each button briefly; hold UP until the menu opens; press START and DOWN together.
   Does every button give `press`, `release` and `key`, in which order, and does holding UP give
   `press` at once or only on release?
2. *Frames*: two minutes of play, then two of *Worst case*, clearing the figures in between. In a
   late wave, the line `cap N, last wave lost x.x %` says where the waves stopped growing and why.
   The page's text costs draw time in every frame, so play with *Instruments* off and switch to
   *Frames* only to read it.
3. *Sensor*, with the *Edition* row at Premium (Lite reads no wrist): lay the watch flat, then tilt it right, left, away and toward you: which number moves,
   and with which sign? Then, with *Shake restarts wave* on, shake it, read the swing, clear it,
   and do the same for a flick and for hard play. The log keeps only the last half minute or so of
   samples, so stop right after each. `new in N% of frames` says whether the accelerometer keeps up
   with tilt steering.
4. Play for five minutes without stopping: does the screen stay lit?
5. *Touch*: in a game with buttons, tap and swipe the screen: nothing should happen. On the title
   and game-over screens a tap starts a game; with tilt steering (Premium) a tap fires. Then turn
   touch off with the watch's own hot key (LIGHT + BACK), play to game over and quit: is touch still
   off? Last, with touch on, leave a game in play by the watch's own controls (a long START) rather
   than *Quit*: does touch work on the watch face?
6. *The menu off a game*: hold UP on the title screen: does the menu (*Settings*, *About*, *Quit*)
   open, with no game started, and does BACK go back to the title screen? The same on the game-over
   screen. Does a short UP there do nothing? In a game, does the pause menu read *Resume*, *Restart*,
   *Settings*, *About*, then this build's rows and *Quit*, and does *About* open the build page? Does
   *Settings* end with *Reset best score*, with no *About*?
