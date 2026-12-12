# Rockits. Design

Status: Ready to build  
Version: 1.34 (waves start at one large rock, min(wave, cap), and the watch sets the cap from its own frames: a wave that lost over 2 % of its time to the clamp holds the next to its count, over 5 % one fewer; per game, every edition, §4.2, §8.3, §8.4, §18, A.5, #73; 1.33: *Shield* is *Auto-shield*, the fourth assist under *Auto mode*: Auto mode off means no shield, and its row, with *Shield recharge* and *Shield bounce*, is hidden on the watch; Premium's Auto mode on by default, Auto-shield 2 s and the other three assists off, so that Premium plays as before; *Shield recharge* is hidden on the watch with a permanent shield too, where it does nothing; Lite shows Auto mode on and the four assists off, locked, §2, §10, §13, §16.1, §16.2, §16.3, A.9, #70; 1.32: the level and fire buttons of tilt and tap mode swap, as a layout's buttons do: each offers all four buttons on the watch, and a choice the other has swaps the two; set to the same one on the phone, the one changed there keeps it and the other takes the button it gave up, against a record of the last read, `tiltSeen`, fire keeping it with no record or both changed, §6.2, §16.1, §16.3, #69; 1.31: *About* leaves the Settings menu and is a row of the long UP's menu on every screen, the pause menu included: Resume, Restart, Settings, About, Quit in play, §2, §4.3, §14, §16.3, §16.4, #67; 1.30: a layout always gives each action to exactly one button: on the watch a button's new choice swaps with the button that had it, and a layout the phone set with an action on two buttons is made whole as the game reads the settings, the button the phone changed keeping its action, and stored, §6.2, §16.1, §16.3; 1.29: *Fire*, single or continuous: in Premium a press can switch continuous fire on and the next off, so that firing needs no hold; Lite single, its row locked, §2, §6.1, §6.2, §6.4, §11.1, §16.1, §16.3, A.9; 1.28: the design catches up with the code, #61: trig calls by event in play, §4.1; no allocation per frame, for memory, since Monkey C counts references, §4.1, §18.4, and the simulator's timer option reads *Jitter and long frames*; the source layout as it is, §4.3; the menu's long press about 0.6 s on the epix Pro, §6.1, §6.5, A.4, §19; auto-thrust waits more than 0.35 s, §13.3; the aim solver's near-linear bound 1e-6 in the simulator as on the watch, B.4, A.7; 1.27: Auto mode, and the watch's menu hides the rows that cannot act, Lite showing Auto mode on and the shield off; *Shot range* reads `× radius`, §2, §10, §13, §16.1, §16.3, A.9; 1.26: `docs/how-it-works.md`, the code explained, its snippets held to the code by `make check-snippets`, §4.3, §17.4; 1.25: layout D: UP and DOWN turn, START fires, BACK kicks, a fourth preset, §6.2, §16.1, §16.3; 1.24: every round watch with the five buttons, an AMOLED or 64-colour MIP screen and Connect IQ 5.2.0 or newer, 51 products, §3; 1.23: the originality review gate passed, §15.5; 1.22: a long UP opens the menu on the title and game-over screens too, and a reset of the best score there makes it 0; 1.21: the product page, `docs/index.html`, in the source layout; 1.20: a reset of the best score keeps the game in progress)  
Date: 2026-12-12  
Owner: Wacek  
Platform: Garmin Connect IQ device app, Monkey C  
Process: [garmin-playbook](https://github.com/wkusnierczyk/garmin-playbook), locally `~/dev/garmin/playbook`  
Reference simulator: [`design/simulator/rockits.html`](simulator/rockits.html), published at https://claude.ai/artifact/BQ87RViffBSD9gAHwnt752

The name is **Rockits**, a rocket among rocks (owner, 2026-12-11; it was "Wrist Asteroids" while it had none). See [Originality](#155-originality) for what the store listing may say.

**What governs what.** This document governs the game: its behaviour, constants, editions and the repository. The garmin-playbook governs how it is built, tested, run in CI, tracked and released; the family rules are in `~/dev/garmin/CLAUDE.md`. Where this document departs from the playbook, it says so and why (§17.7). The playbook's watch-face-only parts (always-on scenes, burn-in, the font scaler, frozen-clock captures, `garmin-<name>-time` naming) do not apply to a device app.

## Contents

1. [Overview](#1-overview)
2. [Tiers](#2-tiers)
3. [Target devices](#3-target-devices)
4. [Architecture](#4-architecture)
5. [World model](#5-world-model)
6. [Input](#6-input)
7. [Ship physics](#7-ship-physics)
8. [Asteroids and waves](#8-asteroids-and-waves)
9. [Collisions](#9-collisions)
10. [Shield](#10-shield)
11. [Tilt steering](#11-tilt-steering)
12. [Shake to restart](#12-shake-to-restart)
13. [Autopilot](#13-autopilot)
14. [Game states and flow](#14-game-states-and-flow)
15. [Rendering](#15-rendering)
16. [Settings](#16-settings)
17. [Build variants, repositories and gating](#17-build-variants-repositories-and-gating)
18. [Testing and validation](#18-testing-and-validation)
19. [Risks and open questions](#19-risks-and-open-questions)
20. [Milestones](#20-milestones)
21. [Appendix A. Constants](#21-appendix-a-constants)
22. [Appendix B. Algorithms](#22-appendix-b-algorithms)

## 1. Overview

A vector-style rock-shooting game for round Garmin watches. The ship sits at the centre, rotates in fixed heading steps, fires bullets and moves by impulse "kicks". Asteroids drift in from the rim, split when shot, and wrap around the round screen antipodally.

The design was developed and tuned in a browser simulator (`design/simulator/rockits.html`, which began as a copy of the published version 8 and has since moved on: the name, the ship and its flame, and the fixes of the first build; the repository's copy is the reference). That simulator models the Connect IQ timer loop, the firmware input events and every mechanic in this document. **The constants in this document are authoritative.** The simulator is the behavioural reference: when this document is silent, match the simulator.

### 1.1 Goals

- A playable, fair game on the wrist at 20 fps, driven by the 50 ms Connect IQ timer.
- Controls that work on 5-button watches without a touchscreen. Touch and tilt are additions, not requirements.
- Two store listings from one **public** repository: a free **Lite** build and a paid **Premium** build, separated at compile time, plus a **development build** with a Lite/Premium switch and instruments, never published to the store (§17.1, §17.5).
- Every mechanic stays inside an explicit tunnelling budget, so collisions are reliable at the worst frame time.

### 1.2 Non-goals for v1

- Sound effects. Vibration is the feedback channel.
- Enemy ships, power-up pickups, leaderboards or online features.
- Watch faces, widgets or data fields. This is a device app only.
- Devices with fewer than 5 buttons and no touchscreen.

## 2. Tiers

Two separate store listings with separate app IDs. Garmin's monetization has no in-app unlock, so Premium is its own app.

| Area | Lite | Premium |
|---|---|---|
| Controls | Layout A fixed, buttons only | Two control modes: buttons, with layouts A, B, C and D, each a preset the player can change; tilt and tap, with a level and a fire button |
| Thrust | Kick on tap, arcade drag | Kick timing, all three drag modes, thrust can be turned off |
| Weapons | Range 1.5 R, single fire (a hold on DOWN autofires) | Range ½, 1, 1.5 or 2 R, optional self-hit, single or continuous fire |
| Waves | More asteroids and faster | Same, plus shake to restart the wave |
| Asteroid vs asteroid | Pass through (as in the arcade original) | Pass through, bounce or split |
| Ship protection | None, contact kills | Auto-shield, an assist under Auto mode, with duration, recharge and bounce settings |
| Assists | None | Auto mode, on by default, and under it auto-shoot, auto-rotate, auto-thrust and auto-shield |
| Settings | None of its own. The on-watch Settings menu lists Premium's settings as inert rows marked `· Premium`, with *Reset best score* live; no phone settings (§16.3) | Phone settings and the same on-watch Settings menu, live |
| About | A row of the menu a long UP opens, on every screen, not in Settings: version, build commit, contact | Same |
| Persisted | High score | High score and settings |
| Heading steps | 32 | 16, 32 or 64 |

Lite's fixed values are listed in [Appendix A](#21-appendix-a-constants), table A.9.

The development build is neither edition: it carries both, a switch between them, and debugging instruments (§17.1).

Monetization facts already established: the merchant account is set up from Switzerland with CHF payouts, and it works (Matrix Time Premium is on sale since November 2026). Garmin keeps 15% of the tax-exclusive price. From the playbook (`reference/store.md`, *Selling Premium*): Premium is priced at its **first** upload and never published free first; only products at API level 3.4 and up are offered for sale. Still open: how VAT is handled (check the first sales report).

## 3. Target devices

### 3.1 Requirements

- Device app support, 5 buttons (LIGHT, UP, DOWN, START, BACK), round display. The touch watches with fewer buttons wait for touch controls (#44).
- **One product list for every build.** The three manifests differ only in id, version and permissions, held together by `make check-manifests` (playbook `reference/editions.md`).
- `minApiLevel` is **5.2.0**, the API the code needs: `WatchUi.configureTouchEvents` (§6.6) is API 5.2.0, and the compiler refuses it for an older product even behind a `has` check (SDK 9.3.0, `descentg2`, 2026-12-12 *(proved)*). Every listed product ships 5.2.0 or newer, from its device definition (playbook `reference/devices.md`).
- Tilt and shake need the accelerometer data listener (`Sensor.registerSensorDataListener`, API 3.0.0 and later). On a product without it, those rows of the Settings menu are not offered (`Edition.hasAccelerometer`). Every listed product has one today.

### 3.2 Display classes

| Class | Examples | Notes |
|---|---|---|
| AMOLED | Fenix 8, Epix, Venu | Full redraw at 20 fps is clean. Check backlight and brightness limits per device. |
| MIP | Fenix 7, FR955, Instinct (monochrome) | Slow pixel response leaves visible trails at 20 fps. Use the high-contrast palette. Instinct needs its own check. |

The reference resolutions are 454 px (AMOLED) and 260 px (MIP). All geometry is in units of the screen radius R, so other sizes scale automatically.

The design is solid high-contrast lines on black with no gradients or alpha, which is the case the playbook says runs on MIP. AMOLED is the primary target; MIP is included where it plays well, decided by looking at it, not by habit (playbook `reference/devices.md`, *Decide the display-type policy*). The MIP palette is a build-time resource path: a generated block in `monkey.jungle` appends `resources-mip` for the ARGB2222 products, as Ferrata Time's `tools/mip-jungle.py` does. A runtime check cannot tell the screens apart.

### 3.3 Device list

Every product whose device definition has a watch-app mode, a round screen, the five buttons, an AMOLED or ARGB2222 (64-colour MIP) display and Connect IQ 5.2.0 or newer, but the Instinct Crossover AMOLED, whose physical hands cover the screen: **51 products, 32 AMOLED and 19 MIP** (SDK 9.3.0's definitions, 2026-12-12; #45). The list, generated from the definitions (`make device-table`), and what is left out and why, are in `docs/devices.md`. Left out: the Instinct Crossover AMOLED (`DENIED` in `tools/device-table.py`, which fails if a manifest lists it), three Descents on Connect IQ 5.1.0 (below the API; they could come in with the touch switch compiled out for them), 36 older MIP watches on Connect IQ 2.4 to 3.4 (below the API, an older and unmeasured processor, nine with 128 KB for an app, none in CI's tester image), the five 16-colour MIP watches (a palette of their own), and every touch watch with fewer than five buttons.

- **Memory.** Every listed product gives a device app 512 KB or more; the development build peaks at about 80 KB in the simulator with the worst-case scene (§17.1), the release `.prg` files are 42 to 51 KB (Lite), 52 to 61 KB (Premium) and 57 to 66 KB (development), the spread being the launcher icon's size and colour depth.
- **Watchdog** (playbook `reference/devices.md`, *The device gate*). The heaviest call, a frame of the worst-case scene with Auto mode and every Premium assist, self-hit and splitting rock physics on (the ship is invulnerable in that scene, so its own collision with the rocks, 32 tests against rock physics' 32 × 32, is the one part left out), needs 30 to 40 % of the 240,000 instructions most products allow, and 60 to 70 % of the 120,000 of the Forerunner 255 and 255S, within the 75 % budget (dev build in the tester image's simulator, 2026-12-12); at 50 % the watchdog stops it in `RockPhysics.collide`. `make gate` (`tools/device-gate.sh`) runs that frame on the weakest product listed at 75 % of its watchdog, and checks its memory against the same share, in CI on every push.
- **Speed.** Not measurable off the watch. The listed products are the Connect IQ 5 generation the owner's two watches belong to (fēnix 7X Solar, epix Pro (Gen 2) 47 mm); whether the slowest of them keeps 18 fps is #11's to measure. Whatever the watch, the waves stop growing where its frames no longer keep the game at real time (§8.4).

The watch the owner wears, `epix2pro47mm`, is the `Makefile`'s default `DEVICE` and the reference for tests and captures.

## 4. Architecture

### 4.1 Principles

- **Update and render are separate.** `update(dt)` changes state; `render(dc)` only reads it. Thrust, drag and every later mechanic change only the update step.
- **Time comes from `System.getTimer()`, not from tick counting.** The 50 ms timer jitters. `dt` is measured, then clamped to `DT_CLAMP` = 0.1 s, which is the worst frame time the tunnelling budget allows.
- **No allocation per frame.** Rocks, bullets and particles live in pools of parallel arrays made when the app starts, with a live count (§5.3). Not for a collector's pauses: Monkey C frees an object by reference counting, as soon as its last reference goes (the SDK's *Objects and Memory* page, `doc/docs/Monkey_C/Objects_and_Memory.html`), and an allocation costs little (the playbook measured 160 small strings a frame at 1.1 % of a watch face's frame, `reference/performance.md`). For memory: the pools, most of what play holds, are made once at their full size, so they cannot grow into an Out Of Memory halfway through a game, which cannot be caught (`reference/performance.md`), and the device gate's worst-case scene (§3.3) measures them full. What play still allocates is small and outside the frame's routine, and not in the gate's figure: the HUD's text when its figure changes, two shake detectors each time play resumes, the vibration profiles once, and the pause and settings menus while they show. What the system hands over, such as tilt's `Sensor.getInfo()` each frame, is outside the rule.
- **Trig by table.** Sine and cosine for heading steps, the rocks' spin and the particles come from tables made in setup (`Trig.SIN` and `Headings`, `source/core/Trig.mc`), and so do the rocks' outlines (`Outline.DX` and `DY`, `source/core/Rocks.mc`, built by `Trig.mc`'s `Sines.table`). In play, `Math.sin` and `Math.cos` are called by event, never by frame: a pair for each fragment of a split (`Game.split`, which also calls `Math.atan2` once for the parent's heading), and two pairs for each rock spawned at a wave's start (`Game.spawnFromRim`). `Math.atan2` also runs in tilt and in the autopilot's aim.
- **Pure core.** Collision maths, wrap, drag and the speed cap (`Physics`), the waves (`Rocks`) and their cap (`Pace`, which is handed the frames' times rather than reading a clock), shake detection (`ShakeDetector`) and the shield's and autopilot's solvers (`Solver`) touch no `Dc` and no Toybox state, so they can be unit-tested and compared against the simulator. The bounces' impulse is worked out where it is applied, on the world's arrays (`Shield`, `RockPhysics`).

### 4.2 Game loop

```
onShow:   timer.start(method(:onTick), 50, true); lastMs = System.getTimer()
onTick:   now = System.getTimer(); ms = now - lastMs; lastMs = now
          game.timed(ms), except on the first tick after onShow (§8.4)
          dt = min(ms / 1000.0, DT_CLAMP); game.update(dt); WatchUi.requestUpdate()
onUpdate: renderer.draw(dc, game)
onHide:   timer.stop(); stop sensor listener
```

Keep the backlight on while playing by calling `Attention.backlight()` from the tick at a low rate (for example once per second). On API 3.2.1 and later it accepts a brightness level. **On a screen with burn-in protection the call throws once the display has been held on for about a minute** (the SDK's `Attention.backlight` page), so it is caught, and from then on the watch's own timeout applies, which every button press restarts. Whether that keeps an AMOLED screen lit through normal play is a question for M0 (§18.3, item 5).

### 4.3 Source layout

The layout of the repository, in the playbook's shape (`reference/editions.md`, `copy-kit.md`). Tools marked *copy* come from the sibling repositories as `copy-kit.md` says; the rest are this project's own.

```
monkey.jungle            shared, names NO manifest: project.typecheck = 3, base.sourcePath = source,
                         generated launcher icon (resources-icon-*) and MIP (resources-mip) blocks
lite.jungle              project.manifest = manifest.xml; appends exclusions premium, dev
premium.jungle           manifest-premium.xml; + premium/source, premium/resources-base; excludes lite, dev;
                         generated blocks of Premium's launcher icons (premium/resources-icon-*)
dev.jungle               manifest-dev.xml; + premium/source, dev/source, premium/resources-base, dev/resources-base;
                         excludes lite, premium
manifest.xml             Lite: its own pinned application id
manifest-premium.xml     Premium: identical to manifest.xml except id and version
manifest-dev.xml         development build: its own id, never uploaded
Makefile                 EDITION ?= dev; build, sim, run, test, check, export, sideload, golden, gate, help, ...
source/
  App.mc                 AppBase: lifecycle, initial view from Edition, onSettingsChanged
  GameView.mc            View: timer, onUpdate → Render
  GameDelegate.mc        BehaviorDelegate: raw key, tap and menu events → Input (§6.1)
  Input.mc               bindings, held state, kick timing
  Layouts.mc             the button layouts' presets and the player's changes to them (§6.2)
  Touch.mc               the touch screen on or off, and the one place that switches it (§6.6)
  Game.mc                state machine, update(dt), waves, scoring, lives
  World.mc               pools for asteroids, bullets, particles
  Config.mc              Lite's fixed values, as the game plays by them (A.9)
  Render.mc              vector drawing, HUD, overlays
  ShipShape.mc           the ship's outline and its flame (§15.2)
  Palette.mc             the colours and the line's width (§15.1)
  Feedback.mc            vibration, and the backlight held on (§4.2, §15.4)
  HighScore.mc           the best score, kept on the watch
  PauseMenu.mc           Menu2: Resume, Restart, Settings, About, Quit; on the title and game-over
                         screens Settings, About, Quit (§14)
  SettingRows.mc         the settings' rows: order, names, values, defaults (§16.1)
  SettingsMenu.mc        Menu2 of every setting; rows built per edition (§16.3); Reset best score last
  About.mc               the About page (§16.4)
  core/                  pure modules, no Toybox state: Physics (wrap, the swept bullet test, drag, the speed cap),
                         Rng, Rocks (sizes, outlines, waves), Pace (the waves' cap, §8.4), Trig (the sine tables,
                         Headings)
  seams/                 the Lite implementations of the seams (§17.2): NoShield, NoAutopilot, ...,
                         and NoProbe, the store editions' (§17.1)
  edition/EditionLite.mc (:lite) the Edition module of the Lite build
  utils/PropertyUtils.mc copy
  tests/                 (:test) tests of core/, the game, the waves' cap, input, touch, menus, EditionTest (:test :lite);
                         Golden.mc, generated by make golden (§18.2)
resources/               shared strings (incl. Premium setting names for Lite's menu), drawables,
                         palette/ (the AMOLED colours), properties/properties.xml with the settingsSchema
                         marker only
resources-mip/           the MIP palette (§15.1)
resources-icon-*/        Lite's launcher icons by size, generated (make icons)
premium/
  source/                Shield, Autopilot, Solver (what the shield and the assists foresee, B.2 to B.5),
                         RockPhysics, SelfHit, Motion (tilt, shake), ShakeDetector, PremiumConfig,
                         EditionPremium.mc (:premium)
  source/tests/          (:test) Premium subsystem tests, SolverTest, EditionTest (:test :premium);
                         PremiumGolden.mc, generated by make golden
  resources-base/        AppName, launcher icon, properties/properties.xml, settings/settings.xml
  resources-icon-*/      Premium's launcher icons by size, generated (make icons)
dev/
  source/                EditionDev.mc (:dev, the Lite/Premium switch), the instruments (§17.1, §18.3):
                         Probe, FrameStats, LoggedMotion; tests/
  resources-base/        AppName of the development build, the switch's property
<edition>/resources-stamp/   the About page's build stamp, written by make before every build; gitignored
tools/                   copy: ci-devices.py, check-manifests.py (with pinned ids), check-lite-invariant.sh,
                         check-store.py, check-settings.py, sideload.sh, make-help.py, release-notes.py,
                         test-release-notes.py, make-golden.py, mip-jungle.py, make-graphics.py (adapted);
                         device-table.py (docs/devices.md's list), device-gate.sh (the device gate, §3.3),
                         check-snippets.py and test-check-snippets.py (how-it-works.md's snippets),
                         check-touch.py (§6.6), launcher_icon.py (make icons), manifest_id.py (a manifest's
                         id, for every tool), sim.sh (find or start the simulator), test-sideload.py
store/lite/, store/premium/   description.txt, whats-new-<version>.txt, graphics/
docs/                    devices.md, development.md, how-it-works.md (the code explained); performance.md
                         to come (§18.5); index.html and images/, the product page
                         on GitHub Pages, served from main's /docs (WebP and JPEG: Pages serves no LFS file)
README.md, LICENSE      the front page; the MIT licence, as in the other Garmin repositories (§19)
.github/                 workflows/: build.yml, release.yml (§17.4, §17.6); ISSUE_TEMPLATE/ copy
.gitattributes           *.png in Git LFS from the first commit
CHANGELOG.md             headings "## X.Y.Z -- YYYY-MM-DD"
CLAUDE.md                what is specific to this project
design/DESIGN.md         this document
design/simulator/        the browser simulator, the source of golden values (§18.2)
```

## 5. World model

### 5.1 Coordinates

- Origin at the screen centre. One unit is the screen radius R. y points down, as on screen.
- A heading of step `h` out of `N` has angle θ = 2π·h/N, measured clockwise from straight up. Its direction vector is (sin θ, −cos θ).
- Render mapping: screen = c + p·s, where c = W/2 and s = W/2 − 1.

### 5.2 Antipodal wrap

The rim is a circle, so rectangular wrap would leave invisible corners. Instead, an object that leaves at angle θ re-enters at θ + π, keeping its velocity. Topologically the play field is a projective plane.

```
lim = 1 + margin
if |p| > lim:  p ← −p · (0.995 · lim / |p|)
```

The 0.995 factor puts the object just inside the limit on the far side, so it cannot flip back on the next frame. Margins: ship `SHIP_R`, asteroid its own radius `r` (it disappears fully before reappearing), bullet 0.

One consequence: every straight line through the centre is a closed loop of length 2 R. A bullet fired from the centre with 2 R range returns to the centre, which matters for [self-hit](#95-own-bullets).

### 5.3 Pools

| Pool | Capacity | Fields |
|---|---|---|
| Asteroids | 32 | x, y, vx, vy, size, rot, spin, ghost, shape seed, dead flag |
| Bullets | 4 | x, y, px, py (previous position), vx, vy, life, age, wrapped flag |
| Particles | 48 | x, y, vx, vy, life, max life |

The asteroid arrays have 48 slots. A frame's fragments sit past the live asteroids until the end of the frame, while the asteroids they came from still hold their slots.

32 live asteroids is a hard bound: a wave has at most 8 large asteroids, and each large one can produce at most 4 small ones. Splits conserve that bound in every collision mode.

## 6. Input

### 6.1 Firmware event model

The game listens to raw events rather than BehaviorDelegate's semantic callbacks. On touch watches, a swipe maps to `onBack` and a tap to `onSelect`, so semantic callbacks would let a stray swipe fire or rotate.

| Event | Use |
|---|---|
| `onKeyPressed(key)` | Sets held state, fires the first rotation step or shot, starts kick timing, or switches continuous fire on or off (§6.4) |
| `onKeyReleased(key)` | Clears held state, completes a short-tap kick |
| `onKey(key)` | Returns `true` for every bound key. |
| `onBack()` | Returns `true` during play, which is what stops BACK, and a swipe, from closing the app. The system asks `onBack` first, and calls `onKey` for BACK only if it returns `false` (the SDK's `BehaviorDelegate` page); in the simulator it comes while the button is still down. A BACK pressed during play is the game's even if the game ends before `onBack` comes. |
| `onMenu()` | Long-press UP, after about 0.6 s (555 to 622 ms on the owner's `epix2pro47mm`, SDK 9.3.0, 2026-12-11 *(proved)*; the UP press itself arrives at once). Opens the menu on every screen (owner, 2026-12-12, #46). In play, the pause menu, undoing what that press did: a kick on press (§6.5), or a turn on UP (§6.2); a shot fired from UP stays fired. On the title and game-over screens, where a short UP does nothing, the menu of §14 without the game's rows, so that *Settings* and *About* are reached without starting a game; it starts none. |
| `onTap(click)` | Premium tilt mode: fire. Title and game-over screens: start. |

LIGHT is handled by the firmware and never reaches the app.

**The watch's hot keys** come first, whatever the app does with the keys, and the SDK gives an app no way to turn them off (9.3.0: `System.DeviceSettings` reads Do Not Disturb, and the setting-changed notification reports it and the touch toggle, but nothing blocks them). They are each player's own settings, so the game cannot know them all. Measured on the owner's `epix2pro47mm`, SDK 9.3.0, 2026-12-11 *(proved)*, with the owner's hot keys:

| Hot key | Does | Collides with |
|---|---|---|
| DOWN + START | locks or unlocks the watch | both rotate buttons of layout B together, which is why there is no shield chord (§10.3); turning with DOWN while firing with START in layouts C and D |
| Long DOWN, about 1 s | Do Not Disturb on or off; the game still gets the key and the ship goes on turning | holding DOWN to rotate (layouts B, C, D) or to autofire (layout A) |
| LIGHT + BACK | touch screen on or off | firing with BACK (layout B), kicking (A, D) or turning (C) while LIGHT is pressed |
| Long START | the watch's controls menu; the game loses the screen | holding START: autofire in layouts C and D, for which Premium has continuous fire (§6.4); a turn on START is by the press alone (§6.2) |

Holding a rotate button keeps turning on DOWN and BACK (§6.2), and leaving the game is through the pause menu, never a long BACK (owner, 2026-12-11, #22). The README says which hot keys a player may want to turn off, and the store texts (M2, M4) will.

**Validate on hardware (M0):** whether `onKeyPressed` and `onKeyReleased` are delivered for all five buttons, the exact event sequence for a long UP press on the fēnix 7X (on the owner's epix Pro the UP press arrives at once, above; some firmware may withhold it until release), and whether two buttons pressed together arrive as two independent presses.

### 6.2 Bindings

The game logic reads actions, never physical keys. There are two control modes, the *Control mode* setting (owner, 2026-12-12, #37): **buttons**, where a layout gives each of UP, START, DOWN and BACK one of four choices, turn left, turn right, thrust (a kick, §7.1) or fire; and **tilt and tap** (Premium, §11), which uses no layout (below). Premium has four layouts, A, B, C and D, each a **preset** with a default (owner, 2026-12-12, #28; D, owner, 2026-12-12, #55):

| Button | Layout A (default, Lite) | Layout B | Layout C | Layout D |
|---|---|---|---|---|
| UP | Rotate ↺; hold for menu | Thrust, a kick on tap; hold for menu | Thrust, a kick on tap; hold for menu | Rotate ↻; hold for menu |
| START (`KEY_ENTER`) | Rotate ↻ | Rotate ↻ | Fire | Fire |
| DOWN | Fire | Rotate ↺ | Rotate ↺ | Rotate ↺ |
| BACK (`KEY_ESC`) | Thrust, a kick | Fire | Rotate ↻ | Thrust, a kick |
| LIGHT | System | System | System | System |

Layout A is the owner's (#26): rotation matters most, so both rotate buttons are under the thumb, and the one long press it uses is DOWN's autofire. It is Lite's only layout, fixed, and Premium's default; it was called C until 1.14, when the default went first and the old A became C. Layout D (owner, #55) puts both turns on the up-down pair, ↻ on UP and ↺ on DOWN, so a turn on UP is a step a press and one on DOWN keeps turning; START fires, as in C, with autofire on a hold only where a long START does nothing else (§6.1), and BACK kicks, as in A. Turning with DOWN while firing with START is the watch's lock chord, as in C.

In Premium the player can change any button of any preset, on the phone and on the watch, and reset a preset to its default (16.1, 16.3). A layout, preset or changed, always gives each of the four actions to exactly one button (owner, 2026-12-12, #65): a layout without fire makes no sense, so no choice can leave one out. With four buttons and four actions, a button that takes another's action gives that button its own: choosing an action for a button **swaps** it with the button that had it. The watch's menu swaps as the player steps a button (§16.3). The phone's list cannot, so the game makes a layout whole as it reads the settings (`PremiumConfig.whole`), every layout, not only the one in play: a button whose value is not what the game last read keeps it, and the other button with that value takes the action left free, the one the first gave up. With nothing read before to compare with (none kept, or a layout stored before 1.30), the buttons keep their values in order UP, START, DOWN, BACK, and a later button with an earlier one's value takes the first action no button has, in the choices' order. What the game read is kept on the watch (`Storage`, `layoutsSeen`), so a change made on the phone while the game was closed is told apart too, and a layout made whole is stored back, as the tilt buttons are (below). The presets each have every action once, and *Reset to defaults* is unchanged. There is no *nothing* among the choices (#37), and a stored value that is no choice, from an older build, reads as that button's default. Values that are choices are not migrated: development builds stored actions where the positions of the four choices are now stored, so a layout changed on them reads differently and is to be reset once (no release stored them). What a button does with a long press is the button's, whatever action it has:

- **UP:** a long press opens the pause menu (`onMenu`, §6.1), which undoes what the press did: a kick on press (§6.5) or a turn. A turn on UP is by the press alone, fire has no autofire, continuous fire comes on at a short press's release (§6.4), and a kick tells a tap from the menu (§6.5).
- **START:** a long press opens the watch's controls on the owner's watch (§6.1), so a turn on START is by the press alone, in every preset (owner, #28). Fire keeps its autofire, for a player without that hot key; with continuous fire (§6.4) it needs no hold.
- **DOWN and BACK:** a turn keeps turning while held, fire autofires. A kick there is on the press: neither has a long press to tell it from. A long DOWN may be a player's Do Not Disturb hot key.
- With thrust off, a kick does nothing.

**Tilt and tap mode** (owner, 2026-12-12, #37) uses no layout: the ship turns by roll and thrusts by pitch alone (§11.1), and a tap on the screen fires, as does pitching the nose up with *Nose up* set to fire (#38). Of the four buttons, two have a job and the other two do nothing:

- The **level button**, START by default, takes the attitude the watch is in as tilt steering's neutral one (§11.1), on the press, and turns nothing. On UP, the long press that opens the menu levels as well, which is harmless. It was a layout action, *Level tilt*, from 1.16 (#31) until 1.17.
- The **fire button**, DOWN by default, fires as fire does on a layout's button: autofire on a hold, none on UP, or continuous fire with *Fire* at *Continuous* (§6.4).
- The other two do nothing, but a long UP still opens the pause menu, with nothing to undo, and BACK is still kept in play (§6.1).
- The two are never the same button, and they **swap** as a layout's buttons do (owner, 2026-12-12, #69): each offers all four buttons, and choosing the button the other has gives the other the one it gave up. The watch's menu swaps as the player steps a button (§16.3); until 1.32 each one's choices left out the other's button, and swapping the two took three steps. The phone's list cannot swap, so the game makes the two apart as it reads the settings (`PremiumConfig.apart`): the one whose value is not what the game last read keeps the button, and the other takes the button the first had. What the game read is kept on the watch (`Storage`, `tiltSeen`), as the layouts' are (above), and kept as it was when the repair could not be stored. With nothing read before (none kept, as on the first read after this change, #69), or both changed on the phone to one button, fire keeps the button and the level button takes the first of START, DOWN, UP and BACK that fire does not have, as before 1.32. The game stores what it repaired, so the watch's menu and the phone show it.

Held state is stored per action: `turn = held[ROT_R] − held[ROT_L]`, with whether the button that holds each direction may keep turning.

### 6.3 Rotation

- A press rotates one step immediately, so taps give precise single steps.
- After the button has been held for `ROT_DELAY` = 0.15 s, rotation continues at N/2 steps per second, which is one full turn every 2 s at any step count. Only on DOWN and BACK: a long UP opens the menu after about 0.6 s, and a long START the watch's controls (§6.1), so there a held button turns its one step and no more (§6.2).
- Holding both rotate buttons gives turn = 0. There is no shield chord: DOWN and START together lock the watch (§6.1), and they are the rotate buttons of layout B. In layouts C and D the same chord is turning with DOWN while firing with START.

### 6.4 Fire

- A press fires at once if fewer than `MAX_BULLETS` = 4 are in flight and at least `MIN_SHOT` = 0.08 s have passed since the last shot.
- Holding fire repeats every `AUTOFIRE` = 0.22 s. Autofire also makes chorded play easier: hold fire with one finger and steer with the other, unless the two are DOWN and START, the watch's lock (§6.1). Autofire on START is only for a watch whose long START does nothing else; on the owner's it opens the watch's controls (§6.1).

Premium's *Fire* setting, `fireMode` (owner, 2026-12-12, #60), chooses how the fire button fires, so that a player whose long START, or long DOWN, is a hot key can keep firing without a hold:

- **Single** (the default, and Lite's): as above. Each press fires a shot, and a hold autofires on DOWN, BACK and START, not on UP.
- **Continuous**: a press on the fire button switches continuous fire on, with a shot at once, and the next press switches it off. While it is on, a shot leaves every `AUTOFIRE` = 0.22 s within the bullet limit, as from a held fire button: it is one, held by the game, through the same gate as held fire, the tap, the autopilot and the nose (§11.1). A hold adds nothing. On UP it comes on at the release of a short press, shorter than `SHORT_TAP` = 400 ms with no menu since, as the kick on release does (§6.5): on the press, a long UP would fire on its way to the menu, about 0.6 s, which is the autofire on UP that §6.2 rules out. A press on UP switches it off at once, as on any other button.
- It governs whichever button fires, in every layout, and tilt and tap mode's fire button (§6.2). The screen tap stays a single shot and *Nose up* fires while the nose is up (§11.1), whatever the setting.
- **What switches it off** besides the button: what lets go of the held buttons, since it is one of them. The pause menu, and anything that hides the game's view; a lost ship, and so game over; a new game, which starts with it off; a shake's restart of the wave (§12.2); a change of settings, from the watch's menu or the phone. A wave's end and the next wave keep it on. A press while the ship is down switches nothing on: inputs are ignored then (§14).
- **No mark.** The ship shows nothing new while it is on: the shots, one every 0.22 s, show it, and the HUD stays as it is (§15.3). The owner is to judge on the watch whether a mark is wanted.

### 6.5 Kick timing on UP

When the kick is on UP (layouts B and C by default), UP does two things: a short tap kicks, and a long press opens the menu. They have to be told apart, by the mode below. A kick on any other button is on the press, whatever the mode: none of them has a long press to tell it from.

| Mode | Behaviour | Cost |
|---|---|---|
| On short release (default, Lite) | Store the press time. On release, kick if the press lasted less than `SHORT_TAP` = 400 ms. | Input lag equal to the tap length, about 100 ms |
| On press, undo on menu (premium option) | Kick on press and remember the velocity change, worn down by drag as the velocity is. If `onMenu` arrives before release, subtract what is left of it. | The ship drifts for about 0.6 s before the menu opens (§6.1, on the owner's epix Pro). The game pauses, so this is tolerable. |

On the owner's epix Pro the UP press arrives at once, and `onMenu` follows on a long press (§6.1, *(proved)*), so both modes work as written there. If a firmware turns out to withhold the UP press until release, both modes become "kick on release" automatically, and a plain `onKey(KEY_UP)` is a clean tap signal.

### 6.6 Touch

Premium tilt mode uses a screen tap to fire. On the title and game-over screens a tap starts a game in both builds. In the pause menu, Menu2 handles touch natively.

Touch is off while a game is played, unless tilt steering is on, whose fire is a tap (#22): `WatchUi.configureTouchEvents({:enabled => false})`, for watch apps in the foreground (the epix Pro among the supported devices). It is switched only while the game has the screen: on again on the title and game-over screens by the game's frames, and on a long UP just before the menu opens, on any screen. Never from the view's `onHide`: there the watch throws (`OperationNotAllowedException` is the SDK's name for a call outside the foreground), which quit the app on a long UP (owner's `epix2pro47mm`, firmware 28.08, Connect IQ 6.0.4, 2026-12-12 *(proved)*; #24). Every call is in a `try`: a call that returns `false` is made again on the next frame, and one that throws stops the switching until the game's view shows again. The game turns touch only off and back to what the player had when it first switched it (`getTouchEventsConfiguration`), never on against a player who turned it off; `make check-touch` holds the code to all this. Leaving the app during play other than by *Quit* (a crash, the system closing it) leaves the last setting: that the watch puts touch back once the app is gone, the SDK's "while application is running in the foreground" suggests and the watch is to show. A stray touch or swipe then does nothing in play. **Validate on the watch:** that taps and swipes do nothing in play with buttons, that a tap starts a game on the title and game-over screens and fires with tilt steering, and whether the game turning touch on again overrides a player who turned it off with the LIGHT + BACK hot key (`docs/development.md`, *What to find out on the watch*).

## 7. Ship physics

### 7.1 Kick thrust

A kick adds a fixed velocity change along the heading:

```
v += KICK · (sin θ, −cos θ)          KICK = 0.18 R/s
if |v| > VMAX: v ← v · VMAX/|v|      VMAX = 0.6 R/s
```

Each kick shows a flame for 0.15 s and gives a short vibration, because a single impulse is otherwise easy to miss.

### 7.2 Drag

Drag is exponential decay with time constant τ. A per-frame multiplier such as `v *= 0.98` must not be used, because with timer jitter it would make drag depend on frame rate.

```
if τ > 0:  v ← v · exp(−dt/τ);  if |v| < 0.004: v ← 0
```

| Mode | τ | Glide per kick (KICK·τ) |
|---|---|---|
| Arcade (default, Lite) | 1.5 s | 0.27 R |
| Light | 4 s | 0.72 R |
| Newtonian | none | unbounded |

The 1979 arcade game also had drag, so Arcade is the authentic default.

**Newtonian deadband:** with quantized headings and a fixed kick, the velocity after kicks in mixed directions generally cannot be cancelled exactly. After a kick, if |v| < KICK/2, set v = 0. Players read this as stopping.

### 7.3 Integration

Each frame, in order: rotation, autopilot (premium), tilt thrust, brake or fire (premium), drag, position += v·dt, wrap with margin `SHIP_R`.

When thrust is off and steering is by buttons, the ship stays fixed at the centre with zero velocity.

### 7.4 Speed cap and tunnelling

Collisions are tested once per frame, so a fast pair can pass through each other between frames. The budget that prevents this:

```
(VMAX + v_small_max · speedMul) · DT_CLAMP  <  SHIP_R + r_small
(0.60 + 0.38 · speedMul) · 0.1              <  0.06 + 0.055 = 0.115
```

At speedMul = 1 the left side is 0.098. Every velocity change in the game (kicks, tilt thrust, all bounces) is followed by the relevant speed cap, and the wave speed ramp is capped by the same inequality (§8.3).

## 8. Asteroids and waves

### 8.1 Sizes

| Size | Radius r | Speed range (R/s) | Points | Inverse mass |
|---|---|---|---|---|
| Large | 0.17 | 0.10 to 0.17 | 20 | 0 (immovable in shield bounce) |
| Medium | 0.10 | 0.17 to 0.27 | 50 | 1 |
| Small | 0.055 | 0.26 to 0.38 | 100 | 4 |

Speeds are multiplied by the wave's `speedMul`. Inverse masses apply to shield bounces relative to the ship (§10.4). Asteroid-to-asteroid collisions use mass ∝ r² instead (§9.4).

### 8.2 Shape and spawn

- Outline: 11 vertices at radius r × uniform(0.72, 1.05), with a random starting rotation and a spin of uniform(−1, 1) rad/s. Generate from a per-asteroid seed rather than storing vertex arrays.
- Spawn: at a random rim angle, at distance 1 + 0.95·r (just outside the screen), moving toward a random point at distance 0.1 to 0.6 from the centre.
- Split: two children of the next size at the parent's position, each heading off at the parent's direction ± uniform(0.4, 1.0) rad, at a speed from the child's range times speedMul. Children get `ghost` = 0.4 s (§9.4).

### 8.3 Waves

- A wave has min(wave, cap) large asteroids: wave 1 one, each wave one more, up to eight from wave 8 on, where `cap` is what the watch keeps up with, eight (`Rocks.WAVE_MAX`) until its frames say otherwise (§8.4). A gentler start (owner, 2026-12-12, #73); until 1.34 it was min(2 + wave, 8), three rocks in wave 1.
- When the field is clear, the next wave starts after 1.2 s. The first wave starts 0.5 s into a new game.
- "WAVE n" shows for 1.4 s.
- Speed ramp ("More and faster", the default and the Lite behaviour): `speedMul = min(1 + 0.1·(wave − 1), SPEED_CAP)`, where

```
SPEED_CAP = ((SHIP_R + r_small)/DT_CLAMP − VMAX − 0.03) / v_small_max ≈ 1.37
```

  This is reached at wave 5. Beyond it, difficulty can only grow through things that do not affect per-frame motion: the count, which grows to wave 8, is the only such lever in v1.

- "More asteroids" (premium option) keeps speedMul = 1.
- The score at the start of each wave is stored as `waveScore`, for the shake restart (§12).

### 8.4 The cap the watch sets

The game steps by the measured interval but never by more than `DT_CLAMP` = 0.1 s (§4.2), so a frame longer than 100 ms makes the game itself run slower than real time, not only less smoothly. Later waves have more rocks, so more pairs to test and more outlines to draw, and on the owner's `epix2pro47mm` the late waves did slow down (#11: a 95th-percentile interval of 87 ms in early play, rising to 109 ms as play went on). Cutting a frame's cost stays #11's. This is the safety net that holds whatever the watch (owner, 2026-12-12, #73): the game times its own frames, and the waves stop growing where the watch no longer keeps up, with no table per model. A fast watch gets the whole curve, a slow one stops where it still keeps up.

- **The criterion.** The game never runs slower than real time. A frame of `t` ms steps the game by at most 100 ms, so it loses max(0, t − 100) ms, and a wave's figure is that loss itself: the time the clamp lost over the wave's frames, summed, against the wave's time, the frames' intervals summed, in per mille. This is the game's slowdown, not a proxy for it: at 2 % the game ran at 98 % of real time over the wave.
- **Why not a percentile.** The rule's first draft, in #74, took the 95th percentile of the intervals, against a bound of 90 ms, and its review dropped it. On the owner's `epix2pro47mm` play with few rocks already reads 87 to 93 ms at the 95th percentile (#11) with about 24 ms of work: the timer's own lateness, and the once-a-second `Feedback.light()` call in `GameView.onTick` (§4.2), one frame in about 17.5, so more than one in twenty. The percentile would then sit at the bound with two or three rocks, and the count settle low on noise. The time lost weighs each slow frame by how much it slows the game: a few slow frames among many cost a fraction of a percent, while rocks that push every frame past the clamp cost tens of percent.
- **The bounds.** `Pace.HOLD` = 20 ‰ (2 %): a wave that lost more holds the next to its count. `Pace.DROP` = 50 ‰ (5 %): a wave that lost more takes a rock off the next. 2 % is a slowdown no player sees, and room for the next wave being a little dearer than the one measured; 5 % is about where the game feels sluggish, and the count must come down. `Pace.CLAMP` = 100 ms is `Physics.DT_CLAMP` in milliseconds, which a test holds it to.
- **When a wave ends**, as the next starts (`Game.advance`), with `n` the large rocks it began with and `lost` the share of its time the clamp lost:

  | lost | The cap for the next waves |
  |---|---|
  | over 5 % | n − 1, never below 1 |
  | over 2 %, up to 5 % | n: no more rocks than this wave |
  | 2 % or less | the curve goes on: at least n + 1, up to 8; a cap above that stays |
  | fewer than 20 frames | unchanged: a second of play at 20 fps decides nothing |

  So once a wave loses time, the waves hold at its count; a later wave that loses 2 % or less lets the next have one more, and the count settles where the watch loses between 2 and 5 %, or less. A shake's restart (§12.2) is the same wave again: it keeps the count and starts the wave's measurement afresh. A shake in the 1.2 s gap after a cleared wave replays that wave too, through the same start, so the cleared wave's figure is not used. Switching *Rocks* off and on in a wave clears the field and cuts the wave short: its frames decide nothing, and the next wave is measured afresh (`Pace.start(0)` in `Game.configure`).
- **What counts.** Only frames of a wave in play: the state is Play or Dying (the lost ship's explosion counts, since the rocks move and are drawn as in play) and rocks are on the field. Not the title or game-over screens, not the 1.2 s between waves with the field clear, and nothing while the menu covers the game, since the timer stops (§4.2). The first tick after the view shows again is left out, so the gap of a pause, a menu or anything that hid the view never counts. The development build's *Worst case* scene (§17.1) is play, so its frames count towards the wave it interrupts.
- **The measurement.** `GameView.onTick` hands each interval to `Game.timed`, which passes it to `Pace` when it counts. `Pace` keeps a histogram of 42 buckets of 5 ms, made with the game, so a frame only adds one to a count and allocates nothing (§4.1). Bucket b holds the intervals over 5(b − 1) and up to 5b ms; the last holds everything over 200 ms. The figure is worked out at the wave's end, in whole numbers: each bucket counts at its middle, 5b − 2 ms, and the last at its lower edge, 200 ms, so frames past 200 ms are underestimated; the clamp makes them rarer anyway, and a wave with many of them is far over 5 % on what is counted. It is cleared at each wave's start.
- **Per game, not stored.** A new game starts with no cap (eight) and no figure. The early waves are cheap, so a game finds the watch's cap again within a few waves, at the cost of one wave that lost time; a stored cap would carry over a figure measured under other conditions (another control mode or *Rock against rock* setting, the development build's *Worst case*, a firmware update) and need a way to forget it.
- **Every edition and control mode.** `Pace` is shared and ungated (§17.2): Lite and Premium, buttons and tilt, both difficulties (with *More rocks*, too, the count follows min(wave, cap)).
- **The development build** shows the cap and the time the last wave lost on its *Instruments* pages: *Fps* shows the cap beside the rocks, *Frames* a line `cap 5, last wave lost 2.9 %` (`-` before a wave has ended with enough frames). The text of *Frames* costs draw time in every frame, so it raises the figures it shows: play with *Instruments* off, or on a page that draws nothing per frame, and switch to *Frames* only to read them.
- **Tests do not depend on timing.** `Game.update` reads no clock and no test calls `Game.timed` but those of the cap, which feed it fixed figures (`PaceTest`), so in every other test and in the golden values (§18.2) the cap stays at eight and the waves follow the curve. The simulator models the same rule from its own frames (its *Timer* option *Slow watch* adds 2 ms a rock, so that the cap shows; its telemetry shows the cap and the figure), but the golden runs step it without a timer, so no frame counts.

## 9. Collisions

Every object collides as a circle. The drawn outlines are never tested.

### 9.1 Radii

| Test | Radius |
|---|---|
| Bullet vs asteroid | r + `BULLET_R` (full r, so a shot through a notch in the outline still counts) |
| Ship hull vs asteroid | `SHIP_R` + 0.9·r (0.9·r is roughly the average outline, which forgives near-misses at the spikes) |
| Shield vs asteroid | `SHIELD_R` + 0.9·r |
| Asteroid vs asteroid | r₁ + r₂ |
| Own bullet vs ship | `SHIP_R` + `BULLET_R`, or `SHIELD_R` + `BULLET_R` when shielded |

All tests compare squared distances; no square roots are needed until a contact is found.

### 9.2 Bullets are swept

A bullet moves about 0.065 R per frame at 20 fps (more when fired from a moving ship), which exceeds a small asteroid's radius. A point test would let bullets pass through. Test the segment from the bullet's previous to current position against each asteroid (point-to-segment distance, Appendix B.1). On the frame a bullet wraps, the segment spans the screen, so use a point test for that frame.

### 9.3 Ship vs asteroid

Point test once per frame, which the speed cap makes safe (§7.4). If the shield is not active and the ship is not invulnerable: split the asteroid (no score), explode the ship, lose a life, enter the Dying state.

### 9.4 Asteroid vs asteroid (premium)

| Mode | Behaviour |
|---|---|
| Pass through (Lite, and premium option) | No test. Matches the arcade original. |
| Bounce (premium default) | Elastic impulse along the contact normal with mass ∝ r². A large asteroid is about ten times a small one. |
| Split | Apply the bounce impulse, then split every medium or large asteroid in the pair. Small ones only bounce. No score. |

Details:

- Only closing pairs (normal relative speed < 0) receive an impulse. Overlapping pairs are always separated, each moved in proportion to its inverse mass.
- Speeds are capped at the size's maximum times speedMul after each bounce. This keeps the tunnelling budget and is the one place energy is not conserved.
- Asteroids with `ghost` > 0 are skipped. Sibling fragments start overlapping; without the 0.4 s grace period they would collide at once and, in split mode, cascade on the first frame.
- In split mode the impulse comes first, so fragments fly off in the post-collision direction.
- Cost: all pairs, O(n²). The worst case is 32 asteroids, which is 496 pair tests per frame, about 10,000 per second. Measure on device in M3. If too slow, use a 4×4 grid and test only neighbouring cells.

### 9.5 Own bullets (premium option)

- A bullet becomes dangerous only after `SELF_ARM` = 0.12 s, because it spawns inside the hull and the shield.
- Swept test against the ship's current position, as in §9.2.
- With the shield active, the bullet is absorbed. Otherwise, if not invulnerable, the ship dies.
- With a 2 R range, a shot from a stationary centred ship returns to the centre (§5.2).

## 10. Shield

Premium only. In Lite there is no shield and contact kills; its menu shows *Auto-shield* off, locked (§16.3).

The shield raises itself and cannot be raised by hand (§10.3), so it is an assist: its setting reads **Auto-shield** and sits under *Auto mode* with the other three (§13; owner, 2026-12-12, #70). Auto mode off means no shield, whatever Auto-shield's own value, which it keeps; `PremiumConfig` folds Auto mode into the shield's duration as into the other assists' fields, so the game sees *Off* then. The property keeps its key, `shield`, so a stored value carries over.

### 10.1 Settings

| Setting | Values | Default |
|---|---|---|
| Duration (*Auto-shield*) | Off, 1 s, 2 s, Permanent | 2 s |
| Recharge | 2, 4, 8 s | 4 s |
| Bounce | Rigid ship, By mass | By mass |

Recharge applies only to timed shields. Bounce applies whenever the shield exists. Both act only with Auto mode on and Auto-shield not off.

### 10.2 States

```
ready ──trigger──► active ──duration elapsed──► recharging ──recharge elapsed──► ready
Permanent: always active.   Off: never active.
```

A collision while recharging kills. Respawn and a new game reset the shield to ready.

### 10.3 Triggers

The shield triggers itself. Each frame, for every asteroid not shot in that frame, solve the time t at which the relative motion first reaches the shield contact distance `SHIELD_R` + 0.9·r ([contactTime](#b2-contacttime)). If any t < `SHIELD_LOOKAHEAD` = 0.2 s, activate. The lookahead must be longer than `DT_CLAMP`, or a fast contact can land between two frames before the shield is up. Because the test uses relative velocity, rocks that will pass wide or are moving away do not waste the shield. With self-hit on, armed own bullets are included.

There was a second trigger, both rotate buttons pressed together, until 1.12. In layout B those are DOWN and START, which lock the watch (§6.1), so it was dropped with its setting (#22).

### 10.4 Bounce

Elastic impulse along the contact normal n (from ship to asteroid), restitution 1:

```
vn = (v_ast − v_ship) · n               only if vn < 0 (closing)
j  = −2·vn / (inv_ast + inv_ship)
v_ast  += j · inv_ast  · n
v_ship −= j · inv_ship · n
then cap both speeds; separate the overlap in proportion to inverse mass
```

| Mode | inv_ast | inv_ship |
|---|---|---|
| Rigid ship | 1 | 0 |
| By mass | 0 (large), 1 (medium), 4 (small) | 1 |

Head-on results for closing speed u, by mass: small asteroid +1.6u and ship 0.4u; medium both u (normal components swap); large 0 and ship 2u. A ship that cannot move (thrust off, button steering) always behaves as rigid.

### 10.5 Feedback

The shield ring pulses while active and flickers for its last 0.4 s at 0.08 s intervals. While recharging, a dim arc fills around the ship.

## 11. Tilt steering

Premium only.

### 11.1 Control law

Angles are in degrees, relative to the neutral attitude captured when a game starts (nobody holds a watch flat while reading it), when tilt steering is turned on, and again on every press of tilt and tap mode's level button (§6.2, #31, #37): played in a new position, the watch laid on a table say, the ship would otherwise turn or thrust by itself until the next game.

```
band(v, dz, full) = 0 if |v| ≤ dz, else sign(v) · min(1, (|v| − dz)/(full − dz))

turn rate   = band(roll, 4°, 22°)  · N/1.6 steps/s       (accumulated; heading stays quantized)
pitch down  = band(pitch, 5°, 22°) > 0 → v += 0.55 · p · dir · dt
pitch up    = band(pitch, 5°, 22°) < 0 → brake: |v| ← max(0, |v| − 0.9 · |p| · dt), direction kept
                                        fire:  fire(AUTOFIRE) every frame, as a held fire button
```

- Roll sets a turn rate, not a heading. The heading stays on the step table, so aiming matches button mode, and the deadzone stops sensor noise from making the ship creep.
- What pitch up does is the *Nose up* setting, `noseUp` (owner, 2026-12-12, #38). **Brake**, the default: pitch up brakes towards zero and stops there, so the ship can come to a full stop. This solves the inexact-stop problem of quantized kicks. **Fire**: pitch up past the dead zone fires as a held fire button does (§6.4), the first shot at once (or as soon as `AUTOFIRE` = 0.22 s has passed since the last shot of any kind: one gate holds held fire, continuous fire, the tap, the autopilot and the nose) and then every 0.22 s while it is held, within the bullet limit; the depth of the pitch does not matter. There is no brake then, and the ship slows by drag alone, as with buttons. Pitch down thrusts in both.
- Sensor values pass a low-pass filter with τ = 0.12 s.
- The flame's width scales with thrust (§15.2).
- In tilt and tap mode no button turns or thrusts: the level button levels, the fire button and a tap fire, and the other two buttons do nothing (§6.2, #37).
- The autopilot treats tilt roll outside the deadzone as manual steering (§13).

### 11.2 Sensor on the device

- Register the accelerometer listener when a game starts and unregister it on pause, game over and exit.
- **The listener is too slow to steer by.** Its `:period` is in whole seconds, 1 at least, so it hands over a second of samples at a time (the SDK's `Sensor.registerSensorDataListener`). Shake detection uses it; tilt polls `Sensor.getInfo().accel` in every frame. The listener stays registered for tilt too, since some devices leave the accelerometer off without one. How often `getInfo()` has a new sample is a question for M0: if it is much below 20 Hz, tilt steering needs rethinking.
- Derive roll and pitch from the gravity vector, each against the other two axes so that neither depends on which way z points: roll = atan2(a_x, √(a_y² + a_z²)), pitch = atan2(a_y, √(a_x² + a_z²)). The watch's x runs across the face and grows as 3 o'clock goes down; y runs along it. The textbook roll = atan2(a_y, a_z), pitch = atan2(−a_x, …) that the design first took turned the ship on pitch and thrust on a right roll (owner's `epix2pro47mm`, firmware 28.08, Connect IQ 6.0.4, 2026-12-12 *(proved)*; #30). So tilting right (3 o'clock down) turns right, and tipping 12 o'clock away from you thrusts, toward you brakes or fires (*Nose up*, §11.1). That y grows as 12 o'clock goes down follows from right-handed axes with z out of the face, whether the sensor reports gravity or the force against it; **the watch is to confirm it.** Taken this way, an angle folds back past a vertical face: from a neutral attitude with the face steeper than about 70°, braking past vertical would fade. The viewing angle keeps play far from that (next bullet).
- Viewing angle limits useful tilt. Full effect at 22° keeps the screen readable.

## 12. Shake to restart

Premium only. Shaking the watch restarts the current wave with a new random layout.

### 12.1 Detection

Input: lateral acceleration at 25 Hz with gravity removed (high-pass, for example the sample minus a low-pass with τ ≈ 0.5 s).

```
Count alternating peaks: samples with |a| ≥ 1.5 g whose sign differs from the previous such sample.
Shake = 3 alternating peaks (2 reversals) within 0.8 s.
After a shake, ignore further shakes for 2 s.
```

Counting alternating peaks, not peak force, is what separates a shake from a hard flick: a flick can peak at 2.4 g but gives one peak above the threshold.

### 12.2 Restart semantics

- Clear asteroids, bullets and particles. Recentre the ship with zero velocity.
- Restore the score to `waveScore`, so reshuffling cannot farm points.
- Lives lost during the wave stay lost.
- Respawn the same wave number at the same speedMul with new random spawn points.
- 1.5 s of invulnerability.
- Ignored on the title screen, in menus and while the ship is exploding. The listener tells of a shake up to a second late (§11.2), so one that arrives within a second of the respawn is ignored too.

### 12.3 Device notes

- The listener must run in button mode too while shake is enabled, and stop on pause.
- In tilt mode the shake jolts the tilt reading. Freeze tilt input from the first jolt (a sample more than 0.8 g away from 1 g) until 0.4 s after the last: the detector itself decides up to a second late, when its batch arrives.
- The shake is looked for along both axes of the watch's face, with one refractory period for the two.
- Check that shaking does not also trigger firmware wrist gestures, and log real shake and play samples in M0 to tune the thresholds.

## 13. Autopilot

Premium only. Four independent assists, auto-shoot, auto-rotate, auto-thrust and auto-shield (§10), which act only while **Auto mode** is on; while it is off, each keeps its own setting (owner, 2026-12-12, #56). Out of the box Auto mode is on, Auto-shield 2 s and the other three off, so Premium plays with the shield alone, as it did before the shield joined the assists (owner, 2026-12-12, #70; from 1.27 to 1.31 Auto mode was off by default, with the shield outside it). `PremiumConfig` folds Auto mode into each assist's field, so the autopilot sees an assist on, and the shield a duration, only when both are. This section covers the three that steer and fire; the shield is §10. Each steps aside while the player steers manually (a rotate button held, or tilt roll outside the deadzone). They are separate settings on purpose: auto-rotate turns toward a threat to shoot it, and from that heading a kick would close the gap, so auto-thrust holds back. Combined, auto-rotate effectively decides what auto-thrust can do.

### 13.1 Auto-shoot

Each frame, if at least `AUTOFIRE` has passed since the last auto-shot and fewer than 4 bullets are in flight:

1. Simulate a bullet fired now along the heading, including the ship's velocity, with lifetime range/`BULLET_V`.
2. For each asteroid, find the closest approach of that bullet within its lifetime ([predictHit](#b3-predicthit)). It counts if the gap is within 0.85·r + `BULLET_R`.
3. Skip asteroids that a bullet already in flight is predicted to hit.
4. Fire at the first remaining match.

### 13.2 Auto-rotate

1. Pick the asteroid with the earliest hull contact within 2.5 s (contact distance `SHIP_R` + 0.9·r + 0.03).
2. Solve the lead angle |p + u·t| = B·t for the earliest positive t, where p and u are the asteroid's position and velocity relative to the ship and B = `BULLET_V` ([aimSolution](#b4-aimsolution)).
3. Round to the nearest heading step and turn toward it the short way round, at the same rate as a held rotate button. Turning at manual speed keeps the assist from playing the game for you.

### 13.3 Auto-thrust

Only when the ship can move, the shield is not active, and more than 0.35 s have passed since the last automatic kick:

1. Find the asteroid with the earliest hull contact within 0.9 s (margin 0.02).
2. Compare the closest-approach gap over the next 2 s with the current velocity and with one forward kick added ([missDistance](#b5-missdistance)).
3. Kick only if the gap widens by more than 0.01 R. The ship can only kick forward, so this is the whole decision. The kick's flame is orange instead of red (§15.2).

## 14. Game states and flow

```
            START or tap                   all lives lost
 Title ─────────────────────► Play ◄──► Dying ───────────► Over
   ▲                          │  ▲  respawn after 1.6 s      │
   │ BACK (not consumed,      │  │                           │ START or tap → Play
   │ app exits)        hold UP│  │Resume or BACK             │ BACK → exit
   │                          ▼  │                           │
   └──────────────────────── Menu ── Quit → exit ◄───────────┘
```

Title and Over have a menu of their own, which the diagram leaves out: hold UP for *Settings*, *About* and *Quit*; BACK goes back to the screen it came from (#46).

| State | Behaviour |
|---|---|
| Title | Demo asteroids drift. START or tap starts a game. Long-press UP opens the menu, and starts no game. BACK is not consumed, so the app exits. Shows the build (LITE, PREMIUM, or DEV with the switch's current edition). |
| Play | Full input and simulation. Long-press UP opens the menu. |
| Dying | 1.6 s explosion. Asteroids keep moving. Inputs are ignored. Then respawn at the centre with 2.5 s of invulnerability (the ship blinks), or go to Over. |
| Over | Shows the score and the high score. START or tap plays again, long-press UP opens the menu, BACK exits. |
| Menu | Menu2 pushed over the game; the timer is stopped. In play, the pause menu, titled *Paused*: Resume, Restart, Settings, About, Quit, in every build (the development build's rows before Quit; *About* since #67, owner, 2026-12-12). BACK resumes. On the title and game-over screens, where START starts a game, titled with the app's name (*Rockits*, *Rockits Premium*): Settings, About, Quit (owner, 2026-12-12, #46); BACK goes back to that screen. One `PauseMenu`, whose rows follow whether a game is in progress. *About* is in this menu on every screen and nowhere else: it is not a setting, so it is not in the Settings menu (#67). |

- A new game: score 0, 3 lives, wave 0, ship at the centre heading up, 1.5 s invulnerability.
- Scoring: 20, 50 and 100 points for large, medium and small asteroids shot by the player. Collision splits score nothing.
- High score: stored with `Application.Storage` under its own key, per app. A game counts however it ends: the last life lost, Restart, or the app left; once, as it ends, so only a game in progress is counted. Lite, Premium and the development build are separate apps, so each keeps its own.
- Resetting the high score (owner, 2026-12-12, #40): *Reset best score* on the watch's Settings menu, in every edition, Lite included, asks *Reset the best score?* (a `WatchUi.Confirmation`); yes starts the best over all games again, and no leaves it. The game in progress is not reset: from the pause menu, on yes that game's score becomes the best, stored and in the game, so that it is 0 only when the game has none yet, and it rises as the game goes on, as for any record (owner, 2026-12-12). With no game in progress, from the title or game-over screen's menu (#46), yes makes the best 0: the game over was counted as it ended and does not come back as the best, at the next game or when the app is left (only a game in progress is counted). The row shows the record as it stands, the game's score once it beats the stored best, the stored best with no game in progress. A shake's roll-back of the score (§12.2) can leave the best above the score the game ends with, the peak the reset stored; no more can be gained that way. The phone has no such row: the high score is in the app's storage on the watch, which the phone's settings do not reach.
- Quit pops the root view, which exits the app.

## 15. Rendering

### 15.1 Style

Vector lines on black. Line width W/190 on AMOLED (about 2.4 px at 454) and 2 px on MIP. Enable `Dc.setAntiAlias(true)` where available (API 3.2.0 and later). The glow in the simulator is not reproducible on the device; do not try.

| Element | AMOLED | MIP |
|---|---|---|
| Asteroids | #E6EFFF | white |
| Ship | white | cyan |
| Flame, the player's kick or tilt | #FF5A4A | red (#FF0000) |
| Flame, the autopilot's kick | #FFB24A | orange (#FFAA00) |
| Bullets | white | yellow |
| HUD text | #C9D4E0 | white |
| Dim text, lives, recharge arc | #7D8A99 | grey (#AAAAAA) |
| Accent (title, shield, menu highlight) | #79E2EE | cyan |

The palette is a `jsonData` resource: the AMOLED one in `resources/`, the MIP one in `resources-mip/`, selected per product at build time by the generated block in `monkey.jungle` (§3.2). The 8-bit MIP screens snap every channel to `00 55 AA FF`, so the MIP column uses only those values.

### 15.2 Shapes

- **Ship:** a space shuttle seen from above, in outline only (owner, 2026-12-11): a slim body and swept wings, ending with the tail on one flat line, the polygon in [Appendix A.2](#a2-ship). The body is no slimmer because the hull is only some 25 pixels wide, 17 on the smaller MIP screens, and its two sides would run together. Whatever the shape, keep it within the hull circle `SHIP_R` and keep the nose at 1.2·`SHIP_R`, so collisions and bullet spawning are unaffected. The spare-lives icons use the same shape.
- **Flame:** a line behind the back and parallel to it, from (−F, 0.9) to (F, 0.9), with F flickering from 0.4 to 0.5, times (0.75 + 0.45·thrust) when driven by tilt, so always narrower than the wings. Red when the player kicks or thrusts, orange when the autopilot kicks (§13.3), so that the assist shows (owner, 2026-12-11).
- **Bullets:** filled circles of radius max(1.5 px, `BULLET_R`·s).
- **Particles:** small squares fading over 0.3 to 1.0 s. Bursts: 5 + 2·size per asteroid destroyed, 18 for the ship, 3 for each shield or bullet impact.

### 15.3 HUD

| Item | Position | Size |
|---|---|---|
| Score | centred, y = 0.13·W | 0.085·W |
| Spare lives (ship icons) | centred row at y = 0.88·W, spacing 0.06·W | 0.022·W |
| "WAVE n" | centre + 0.2·W | 0.06·W |
| Title ("ROCKITS"), build label above, prompt below | centred | see simulator for positions |

Spare lives show lives − 1 while playing, because the ship on screen is one of them.

### 15.4 Feedback

Vibration via `Attention.vibrate`: a short pulse (about 20 ms) per kick, a longer one (about 160 ms) when the ship is hit.

### 15.5 Originality

Copyright protects a game's expression (its artwork, animation, sounds and overall look), not its idea or rules. In *Atari v. Amusement World* (1981), a rock-shooting game sharing 22 similarities with *Asteroids*, including three rock sizes, splitting and the ship controls, was found not to infringe. In *Tetris Holding v. Xio Interactive* (2012), a clone with the same rules but a copied visual design was found to infringe. Risk grows as copied visual choices accumulate, so this section is a requirement, not a preference. The name *Asteroids* is a separate matter: it is an Atari trademark.

**Free to use** (ideas and rules): rotating ship, shooting, thrust, three rock sizes, splitting into two, screen wrap, lives, waves, scoring by size.

**Must be original:**

| Element | Requirement |
|---|---|
| Product name and title treatment | No "Asteroids" in the name, on-screen title, icon or store title. |
| Ship silhouette | Our own design, not the notched triangle (§15.2). Record the final polygon in Appendix A. |
| Flame | Our own shape, matched to the new ship. |
| App icon and store artwork | Our own, built from our ship and rocks, never from the original. |
| HUD | Our own layout (§15.3). Use device fonts or our own; do not imitate the original's score font. |
| Colour | Keep the palettes in §15.1. |

**Already original, keep as is:** rock outlines generated per asteroid from a seed (§8.2), never a fixed set of shapes; antipodal wrap on a round screen; kick thrust; the shield; tilt steering; the autopilot; shake to restart.

**Must not use:** the original's sound effects or recreations of them; its flying-saucer enemies (any future enemy gets its own design); its fixed rock outlines; its screenshots, artwork or logo anywhere, store listing included.

**Store description:** describing the genre, for example "an asteroid-shooting arcade game for your wrist", is fine. Do not present the app as *Asteroids* or as a version of it.

**Review gate before M2:** put screenshots of the title screen, gameplay and icon side by side with the original and check each row of the tables above. Record the outcome in the repository. This is general guidance, not legal advice; a short review by an IP lawyer before the commercial release is recommended.

**The gate's outcome: passed, 2026-12-12 (#10).** Checked on captures of the real app, Lite and Premium on `epix2pro47mm` (`make graphics`, the store gallery in `store/<edition>/graphics/`: play, a later wave, the title and game over, and Premium's shield and autopilot flame), the launcher icon at 60 and 40 px and enlarged, the store covers, and the store texts. The original was compared from its well-known look (a notched triangle ship, four fixed rock outlines, two saucers, a two-note heartbeat, the score in its own vector digits at the top left with the lives under it), not from its screenshots, which this repository does not hold (above). Row by row:

| Element | Found |
|---|---|
| Name and title treatment | *Rockits*; the title screen's ROCKITS in the device font, in the accent colour, with the build label above. No "Asteroids" in any name, string, icon, store title or store text. The browser simulator's labels say *Rocks* too (*Rocks*, *Rock against rock*, *More rocks*). Internal identifiers still say it, which no player sees: the property key `asteroids` (the *Rocks* setting), the string id `SettingAsteroids`, the simulator's setting keys and function names, and names in the tests and `tools/make-golden.py`; left as they are, for the owner to decide (renaming the key resets that setting once) |
| Ship silhouette | The shuttle outline of A.2, not a notched triangle; the spare-lives icons are the same outline |
| Flame | A straight line behind the flat back, red, orange for the autopilot; not a flickering V |
| Rock outlines | Eleven vertices per rock from its seed (8.2): every capture shows a different set of irregular outlines, no fixed shapes |
| Sounds | None: the game has no sound, only vibration (1.2, 15.4) |
| Saucers | None; the game has no enemy |
| App icon, covers, store artwork | Drawn from our ship outline and two seeded rocks (`tools/launcher_icon.py`), Premium's icon and cover with the family's gold star; the gallery and the hero are captures of the game. Nothing of the original's artwork, screenshots or logo |
| HUD and fonts | Device fonts only. The score centred at the top, the spare lives in a centred row at the bottom, WAVE n below the centre: not the original's layout or digits |
| Colour | The palettes of 15.1: near-white rocks, a white ship, a cyan accent, a red or orange flame, on black |
| Store description | Describes the genre ("a rock-shooting arcade game"); never presents the game as the original or as a version of it |

One rule matches the original exactly: 20, 50 and 100 points for large, medium and small rocks (14). Scoring by size is a rule, free to use (above); it is noted so that the owner knows. The recommended lawyer's review has not been made.

## 16. Settings

Every setting is Premium's. Lite has none of its own, but shows Premium's in its on-watch menu as inert rows (§16.3). The infrastructure follows the playbook (`reference/settings.md`) and is built once, in M3, before the first Premium feature.

### 16.1 Properties

Store each setting as an integer list property. Premium's property table is `premium/resources-base/properties/properties.xml`, which joins Lite's `resources/properties/properties.xml`; Lite's declares only the `settingsSchema` marker, since a table with no property crashes `Properties.getValue` uncatchably. The phone settings screen is `premium/resources-base/settings/settings.xml`, so only Premium has one. The on-watch Settings menu edits the same properties. Read them at start through `PropertyUtils` and again in `onSettingsChanged()`. A value set on the watch is saved at `onStop()`, not at `setValue()`.

This table is the schema. `tools/check-settings.py` reads it and holds the property table, the phone screen (order, names, number of entries) and the menu's rows and Lite's locks to it, so keep its columns and its order.

| Key | Values (first is index 0) | Default | Depends on |
|---|---|---|---|
| steer | buttons, tilt and tap | buttons | the control mode; hidden without accelerometer |
| layout | A, B, C, D | A | steer = buttons |
| aUp | turn left, turn right, thrust, fire | turn left | layout A's UP; a layout's four buttons have the four actions, one each (§6.2) |
| aStart | turn left, turn right, thrust, fire | turn right | layout A's START |
| aDown | turn left, turn right, thrust, fire | fire | layout A's DOWN |
| aBack | turn left, turn right, thrust, fire | thrust | layout A's BACK |
| aReset | keep, reset | keep | resets layout A to its default; back to keep once done; the phone's only |
| bUp | turn left, turn right, thrust, fire | thrust | layout B's UP |
| bStart | turn left, turn right, thrust, fire | turn right | layout B's START |
| bDown | turn left, turn right, thrust, fire | turn left | layout B's DOWN |
| bBack | turn left, turn right, thrust, fire | fire | layout B's BACK |
| bReset | keep, reset | keep | resets layout B to its default; back to keep once done; the phone's only |
| cUp | turn left, turn right, thrust, fire | thrust | layout C's UP |
| cStart | turn left, turn right, thrust, fire | fire | layout C's START |
| cDown | turn left, turn right, thrust, fire | turn left | layout C's DOWN |
| cBack | turn left, turn right, thrust, fire | turn right | layout C's BACK |
| cReset | keep, reset | keep | resets layout C to its default; back to keep once done; the phone's only |
| dUp | turn left, turn right, thrust, fire | turn right | layout D's UP |
| dStart | turn left, turn right, thrust, fire | fire | layout D's START |
| dDown | turn left, turn right, thrust, fire | turn left | layout D's DOWN |
| dBack | turn left, turn right, thrust, fire | thrust | layout D's BACK |
| dReset | keep, reset | keep | resets layout D to its default; back to keep once done; the phone's only |
| tiltLevel | UP, START, DOWN, BACK | START | steer = tilt and tap; never the fire button's: a choice of it swaps the two |
| tiltFire | UP, START, DOWN, BACK | DOWN | steer = tilt and tap; never the level button's: a choice of it swaps the two; hold for autofire, not on UP |
| noseUp | brake, fire | brake | steer = tilt and tap; what pitching the nose up does (§11.1) |
| thrust | off, kick | kick | hidden on the watch in tilt and tap mode |
| kickTiming | release, press | release | thrust = kick; the kick on UP; hidden on the watch in tilt and tap mode |
| headings | 16, 32, 64 | 32 | |
| shake | off, on | on | hidden without accelerometer |
| fireMode | single, continuous | single | the fire button: a shot a press, or a press switches continuous fire on and the next off (§6.4); never hidden |
| range | 0.5, 1, 1.5, 2 R | 1.5 | read `0.5 × radius` to `2 × radius` |
| selfShoot | off, on | off | |
| autoMode | off, on | on | the four assists act only with it on |
| autoShoot | off, on | off | autoMode on, else hidden on the watch |
| autoRotate | off, on | off | autoMode on, else hidden on the watch |
| autoThrust | off, on | off | autoMode on, else hidden on the watch; ship can move |
| shield | off, 1 s, 2 s, permanent | 2 s | *Auto-shield*; autoMode on, else no shield and hidden on the watch |
| recharge | 2, 4, 8 s | 4 s | a timed shield (autoMode on, shield 1 s or 2 s), else hidden on the watch |
| bounce | rigid, mass | mass | a shield (autoMode on, shield not off), else hidden on the watch |
| asteroids | on, off | on | |
| astHits | pass, bounce, split | bounce | asteroids on |
| difficulty | count, speed | speed | |
| drag | none, light, arcade | arcade | ship can move |

### 16.2 Applying changes

- Changing the heading count remaps the current heading: h ← round(h·N_new/N_old) mod N_new.
- Changing the shield settings, Auto mode among them, resets the shield to ready.
- Turning asteroids off clears the field and stops waves. Turning them back on starts a wave after 0.5 s.
- When the ship can no longer move (thrust off and button steering), zero its velocity and recentre it.

### 16.3 The on-watch menu in each edition

The playbook's rule (owner, 2026-12-08, `reference/editions.md`, *Three builds*): Lite and Premium have the same on-watch Settings menu, and in Lite the items only Premium offers are there too, as a teaser.

- `source/SettingsMenu.mc` is shared. It opens from *Settings* in the menu a long UP gives, in play and on the title and game-over screens (§14, #46). It is a `Menu2` with one `MenuItem` per row of §16.1 that the watch shows, the current value as the sub-label, and select stepping to the next value. The value and label lists sit next to each other, in `settings.xml`'s order.
- In Lite, every setting's row is locked (*Reset best score* stays live): a plain `MenuItem` whose value line reads, for example, `32 · Premium`, showing Premium's default. Select does nothing. *Auto mode* reads `On · Premium`, Premium's default, so that the four assists show below it as a teaser, each `Off · Premium` (owner, 2026-12-12, #56, #70). *Auto-shield* is the one row that shows another value than Premium's default: `Off · Premium`, as Lite plays, so its recharge and bounce are hidden (`SettingsMenu.liteValueOf`). Not an `IconMenuItem` with a star and not a `CustomMenu`: both were tried in Heartrate Time and failed on the watch (`reference/settings.md`, *Lite's menu with Premium's settings*).
- Rows are made by one function of (key, current settings, premium), so one test suite checks Lite's locked rows and Premium's live ones in any build. A test asserts that select on a locked row never writes a property.
- Rows that need the accelerometer are left out on products without it (§3.1).
- Rows that cannot act are hidden, and come back in their place when they can (owner, 2026-12-12, #56): the four assists, *Auto-shield* among them, while *Auto mode* is off, *Shield recharge* and *Shield bounce* while there is no shield (*Auto mode* or *Auto-shield* off), *Shield recharge* also while the shield is permanent, which never recharges, and *Thrust* and *Kick fires* in tilt and tap mode, where the ship thrusts by pitch. Until 1.26 no row came or went, since `Menu2` cannot dim a row and rows that come and go move the others. The owner prefers a shorter menu to rows that do nothing, and for these rows the move does no harm: each follows the row that governs it, so select on that row changes only the rows below it, and the rows above and the focus stay where they were. `Menu2` has no insert, so the open main list remakes its rows in place from the first that differs (`updateItem`) and adds or deletes rows at its end, rather than being replaced by a new menu; a change from the phone reaches it the same way (`SettingsMenu.refresh`). Every other row whose *Depends on* is not met (auto-thrust and drag when the ship cannot move, *Kick fires* with thrust off, *Rock against rock* with rocks off) stays live and has no effect until it is.
- The controls are submenus, one per control mode (§6.2; owner, 2026-12-12, #37):

  ```
  Control mode: Buttons | Tilt and tap
  Buttons ▸                          (in buttons mode)
    Button layout: A | B | C | D
    Customise layout <current> ▸
      UP, START, DOWN, BACK: Turn left | Turn right | Thrust | Fire
      Reset to defaults              (one press)
  Tilt and tap ▸                     (in tilt and tap mode, in the same place)
    Nose up: Brake | Fire
    Level button: UP | START | DOWN | BACK
    Fire button: UP | START | DOWN | BACK
  the other settings, then Reset best score
  ```

  The mode's submenu row follows *Control mode* at once and stays in its place, so no other row moves. *Customise layout* names the current layout and opens its buttons. Select on a button steps it to the next action, and the button that had that action takes the one it gave up (#65): the layout keeps each action on one button at every step, and the rows of both buttons show their new values at once, refreshed in place. *Reset to defaults* puts that layout's four buttons back to their defaults at once. Select on the level or fire button steps it to the next of the four buttons, and when that is the other's, the other takes the one it gave up (#69), both rows showing it at once. In a submenu a row's name is short (*UP*, *Nose up*, *Level button*); the phone's say whose they are (*Layout A: UP*, *Tilt: nose up*, *Tilt: level button*). Lite shows the same tree, its rows locked and *Reset to defaults* marked *Premium*, in buttons mode with layout A.
- *Fire* (#60) sits with the weapons' rows, before *Shot range* and *Own bullets hit ship*, and is never hidden: it acts in both control modes, on whichever button fires. Lite shows it `Single · Premium`, Premium's default and the way Lite fires.
- *Shot range*'s values read `0.5 × radius`, `1 × radius`, `1.5 × radius` and `2 × radius` on the watch and the phone: R is this document's unit, not a word a player knows (#56).
- *Reset best score* follows the settings, the menu's last row: an action, not a setting of §16.1, so it is in no table and not on the phone. Its sub-label is the best score as it stands, the game in progress's once it beats the stored one (the stored one on the title and game-over screens), *Best 340*, in the game-over screen's words, and it is live in every edition, Lite included (§14).
- The phone's settings are a flat list that cannot hide rows or follow the current layout, so it has every row of §16.1, in its order: control mode, layout, each layout's buttons with its reset, the level and fire buttons, nose up, then the rest. There, too, the assists, *Auto-shield* among them, act only with *Auto mode* on. Where a setting cannot act, a layout's *reset* is a list the player sets to *reset*: the game applies it when it reads the settings, and sets it back to *keep*. Nor can the list swap a layout's buttons: one set to another's action leaves two with it, until the game reads the settings and makes the layout whole, the button changed there keeping its action and the other taking the one left free (§6.2, #65). The level and fire buttons set to one button there are made apart the same way, the one changed there keeping it (§6.2, #69). The watch shows no reset rows; it has *Reset to defaults*.
- Many rows: group them under submenus that match §10 to §13 (Controls, Weapons, Assists, Shield, World) if the flat list is too long on the watch. Decide at the first sideload.

### 16.4 About

A row of the menu a long UP opens, on every screen and in every edition (§14): the fourth in play, after *Settings* (#67), and the second on the title and game-over screens (#46): *About*, sub-label *Build information*. It is not in the Settings menu, being no setting (owner, 2026-12-12, #67; until 1.31 it was that menu's last row too). It pushes a plain `View` with the version, the build commit (seven hex digits, `-dirty` for uncommitted work) and the contact, stamped in at build time by `make`. The playbook's `reference/settings.md`, *An About entry*, has the mechanism, its guards and its traps; copy them.

## 17. Build variants, repositories and gating

### 17.1 Three builds

One codebase, three apps, in the playbook's shape (`reference/editions.md`, *The shape* and *Three builds*). Every build is `monkey.jungle;[tool jungles;]<build>.jungle`, the build's jungle last; `monkey.jungle` names no manifest, so opening it alone fails loudly.

| Build | Command | Jungle | Manifest | Ships |
|---|---|---|---|---|
| Lite | `make build EDITION=lite` | `lite.jungle`: excludes `premium`, `dev` | `manifest.xml` | free store listing |
| Premium | `make build EDITION=premium` | `premium.jungle`: adds `premium/source`, `premium/resources-base`; excludes `lite`, `dev` | `manifest-premium.xml` | paid store listing |
| Development | `make build`, `EDITION=dev` | `dev.jungle`: adds `premium/source`, `dev/source`, `dev/resources-base`; excludes `lite`, `premium` | `manifest-dev.xml` | sideloaded only |

`EDITION ?= dev`, so a slip never builds Premium.

The development build carries both editions with a Lite/Premium switch in its own menu, and the instruments: frame-time distribution and fps, the input-event log (as in the simulator's *Firmware events* panel), the accelerometer sample logger, memory. M0's probe app (§18.3) is its first version. `tools/check-store.py` proves no development string reaches a store build, on the release `.prg` files (`make check-store`) and in the signed bundle itself (`make check-bundle`), and no Premium string reaches Lite's.

### 17.2 Seams

Edition-specific behaviour sits behind seams, chosen in one place: the `Edition` module. Each build defines it once:

| File | Annotation | On the path of | `Edition` returns |
|---|---|---|---|
| `source/edition/EditionLite.mc` | `(:lite)` | every build; excluded by Premium and dev | the Lite implementations |
| `premium/source/EditionPremium.mc` | `(:premium)` | Premium, dev; excluded by dev | the Premium implementations |
| `dev/source/EditionDev.mc` | `(:dev)` | dev only | either set, by the switch, at run time |

The Lite implementations live in `source/seams/`, unannotated, because the development build needs them too; Premium's live in `premium/source/`. The shared code calls `Edition`, never an annotation, as the playbook recommends: `Edition.isPremium()` and the seams then reach the development build's switch (§17.7).

With the development build's switch on Lite, the game reads no Premium settings, so the records of what it last read, `layoutsSeen` and `tiltSeen` (§6.2), are not updated: a change made on the phone then is judged against the older record once the switch is back on Premium. Only the development build has the switch, so no player meets it.

| Seam | Lite (`source/seams/`) | Premium (`premium/source/`) |
|---|---|---|
| `Edition.isPremium()` | `false` | `true` |
| Config | constants from Appendix A.9 | `PremiumConfig`, which reads `Application.Properties` (§16.1) |
| Shield | `update` no-op, `isActive` false | §10 |
| Autopilot | `step` no-op | §13 |
| RockPhysics | `collide` no-op (pass through) | §9.4 |
| SelfHit | `check` no-op | §9.5 |
| Motion | no sensor listener; roll and pitch 0; no shake | §11, §12 |
| Settings rows | locked (§16.3) | live |

Shared and ungated: the game loop, input bindings, kick thrust, drag, wrap, waves, their cap (§8.4) and speed ramp, ship, bullet and asteroid collisions, scoring, rendering, the pause menu, the Settings menu shell, About and the high score.

The arrangement fails closed:

| Mistake | Result |
|---|---|
| `premium.jungle` or `dev.jungle` misses an exclusion | two `Edition` modules → redefinition error |
| `premium/source` put on Lite's path | Lite's release PRG changes → `make check-lite` fails |
| Exclusions swapped between jungles | compiles; the `EditionTest` pair fails, because each edition asserts its own `AppName` |
| A manifest id swapped or regenerated | `make check-manifests` fails against the pinned ids |

Do not gate with a `const PREMIUM` flag tested in `if` statements: both paths would still compile into both builds.

### 17.3 Per-build files

| | Lite | Premium | Development |
|---|---|---|---|
| Manifest | `manifest.xml` | `manifest-premium.xml` | `manifest-dev.xml` |
| Application id | pinned | pinned | pinned |
| `AppName` | `resources/` | `premium/resources-base/` | `dev/resources-base/` |
| Properties | the `settingsSchema` marker | + Premium's table | + Premium's table, + the switch |
| Phone settings | none | `settings.xml` | `settings.xml` |
| Permissions | none | `Sensor` if the accelerometer needs it | as Premium |

The three ids live in one place that `make check`, `make export` and CI check every manifest against; a check that reads the expected ids from the manifests themselves cannot catch a swap, which would publish Premium free under Lite's listing. `tools/check-manifests.py` holds the product lists identical and allows only id, version and permissions to differ (as Ferrata Time's allows for its demo app), so the free app asks for no permission it does not use.

### 17.4 CI

CI follows the playbook (`reference/ci.md`), with `build.yml` and `release.yml` copied from the siblings as `copy-kit.md` says, on **GitHub-hosted runners**, which cost nothing on a public repository.

- **Runner.** `runs-on: ubuntu-latest`. The owner's rule: self-hosted runners are for private repositories only. On a public one, anyone's pull request could run code on the machine.
- **Image.** Our tester image, `ghcr.io/wkusnierczyk/connectiq-tester`, pinned by digest with the release tag in a trailing comment, as the playbook's *Shared infrastructure* table gives it. It is private: the jobs need `credentials` and `permissions: packages: read`, and the owner grants this repository read access on the package once, in the package's settings (*Manage Actions access*). A pull request from a fork cannot pull the image, so it runs only the jobs on a bare runner.
- **Triggers.** Pushes to `main` and `dev-*`, and every pull request (`release.md`, *The release branch*).
- **Jobs.** A checks job (`make check`: the manifests, the settings, `docs/how-it-works.md`'s snippets against the code, the tools' tests, the release check's refusals, the help); a build matrix over `EDITION` (`lite`, `premium`, `dev`): one product per `deviceFamily` from `tools/ci-devices.py` (the oldest Connect IQ in each), `make check-mip` and `make check-device-table`, `make check-icons` on the Lite leg (it sizes the icons from the device definitions, which only the image has), and for the store editions `make export` (which compiles every product) and `make check-bundle` on the bundle, as `release.yml` runs them; unit tests per edition in the container, one job each (two simulator sessions in one job hang); the device gate, `make gate` (§3.3), in a job of its own; `make check-lite` on the Lite leg; the bundle's build stamp checked as `release.yml` checks it.
- **The three traps** (`reference/ci.md`): `actions/checkout` with `lfs: true` and `git-lfs` in the container; `HOME: /root` on the container jobs; no process substitution, and a guard against an empty device list. Read the log of a green run once before trusting the badge.
- **Before pushing:** `make check` and `make test` on the owner's watch only; other products are CI's.

### 17.5 Repository

One **public** repository, `garmin-rockits` (`garmin-asteroids` until 2026-12-11), holds everything: all three builds, tests, tools, CI, store texts, this document and the simulator. This is the playbook's default shape, as in Matrix Time (`reference/editions.md`, *One repo, per-edition jungles*).

- **The Premium source is public.** Anyone with the SDK and a developer key could build and sideload Premium. Accepted: few store users would, and the store keys on the application id, so a copy cannot take over the listing. The MIT licence lets a copy be republished too, under another name (§19).
- **Outside contributions** may arrive as pull requests. Before code from someone else ships in Premium, get their agreement to that, for example through a short contributor licence agreement. Until that exists, do not merge outside code.
- **No secret goes into the repository.** The developer key lives only in the `release` environment (§17.6), never as a repository secret, and never in a file.

### 17.6 Releases

As the playbook's `release.md` says, with nothing specific to this app:

- Every release goes through `dev-<version>`: issues labelled `release:<version>`, one PR per issue, each squash-merged after its independent review and CI; the owner fast-forwards `main`; the tag `v<version>` goes on `main`'s head.
- A `v*` tag is a code release of the repository. Each edition's version is its own manifest's; no manifest is ever ahead of the tag. `CHANGELOG.md` headings read `## X.Y.Z -- YYYY-MM-DD`; `store/<edition>/description.txt` exists for each edition, and `whats-new-<version>.txt` for each edition at the tag's version. `tools/release-notes.py` refuses a tag without them.
- `release.yml` refuses a tag that is not on `main` or that `tools/release-notes.py` refuses (`make check-release VERSION=x.y.z` runs the same check before the tag), builds both bundles in the `release` environment, which holds the developer key and admits only `v*` tags (three API calls, made when the environment is created; `docs/development.md`, *Releases*), checks each bundle's name, build stamp and contents (`make check-bundle`), and drafts the GitHub release. The owner uploads to the store.
- **Lite frozen once Premium exists:** Lite takes defect fixes only; features go to Premium (`reference/editions.md`, *Freezing Lite*).

### 17.7 Departures from the playbook

| Playbook | Here | Why |
|---|---|---|
| Watch-face material: always-on, burn-in, font scaler, frozen-clock captures, `garmin-<name>-time` | Not applicable | A device app with system fonts and no always-on scene |
| Edition manifests differ only in id and version | Permissions may differ too (§17.3) | Lite does not read the accelerometer |
| Edition choices by annotation or at run time, case by case | Always through the `Edition` module (§17.2) | One place to read, and the development build's switch reaches every choice |
| The device gate, `tools/check-devices.py --run`: every group of limits, run from the real clock, the needed share found by bisection | `make gate` (`tools/device-gate.sh`, §3.3): one product, the weakest listed, the worst-case scene held, at 75 % of its watchdog and memory, pass or fail, in CI | `check-devices.py` hooks a watch face's `onUpdate`; a game's heaviest frame needs a scene set up, not the clock. One product suffices because the limits are ordered: `fr255` and `fr255s` have the least watchdog (120,000) and memory (512 KB) of every listed product, and the rest share their Connect IQ generation; the shares on the others (30 to 40 %) were found once by bisection (§3.3) |

## 18. Testing and validation

### 18.1 Unit tests

The playbook's rules apply (`reference/testing.md`): the arithmetic lives in pure modules (`source/core/`, `premium/source/`) with `(:test)` functions beside them in `source/tests/` and `premium/source/tests/`; `make test` is gated on the runner's summary line and runs on the owner's watch only in the simulator; CI runs it per edition. Private members are unreachable from a test, so design for testability rather than for encapsulation.

Coverage of the pure core:

- wrap: crossing, margin, no double flip on the next frame
- `segHit`, `contactTime`, `predictHit`, `aimSolution`, `missDistance` (Appendix B)
- impulse: momentum and the head-on Δv table in §10.4; asteroid-asteroid with masses r²
- kick: cap, Newtonian deadband, press-then-undo restores velocity exactly
- drag: frame-rate independence (one 0.1 s step equals two 0.05 s steps)
- speed ramp and `SPEED_CAP` value; the waves' curve, min(wave, cap)
- the waves' cap (§8.4), from fixed figures: at 2 % lost or less the curve goes on, over it the count holds, over 5 % one fewer, never below one; the time lost from the buckets, a few slow frames among many not holding the waves; `Pace.CLAMP` equal to `DT_CLAMP`; *Rocks* off and on deciding nothing; frames off a wave not counted; a restart keeps the count; a new game has no cap
- shake detector: a 5 Hz shake at 2.2 to 3 g passes, a single 2.4 g flick fails, the refractory window holds
- heading remap between 16, 32 and 64 steps
- the edition guards: the `EditionTest` pair; Lite's locked rows never write a property (§16.3)

### 18.2 Golden values from the simulator

The watch is tested against the simulator's output, never against its own (playbook `reference/testing.md`, *Golden values from a browser simulator*, Climber Time's `tools/make-golden.py`). `make golden` copies `design/simulator/rockits.html`, appends a probe inside the page's script, runs headless Chrome with `--dump-dom`, reads a JSON `data-` attribute back and writes a `(:test)` Monkey C module of constants.

- Seed both random generators identically (`Rng` on the watch, a seeded replacement for `Math.random` in the probe), so a wave layout reproduces.
- Pin more than positions: sizes, speeds, wave plans, shield states, scores after scripted inputs. A draw that changes only a size never moves a position.
- If the watch and the simulator disagree, this document governs. Fix whichever is wrong, update the simulator in `design/simulator/` and republish it, then regenerate the goldens.

### 18.3 Hardware probes

Milestone M0 builds the first version of the development build's instruments (§17.1), which logs, on each of the owner's watches:

1. Every input event with timestamps: press, release, `onKey`, `onMenu`, for each button, short and long presses, and two-button chords.
2. Timer intervals over a minute at 50 ms, idle and with a full redraw.
3. Frame cost: time for 32 asteroid outlines, the HUD and 4 bullets.
4. Accelerometer samples: axis orientation at known tilts, shaking, flicking, normal wrist play.
5. Backlight behaviour while the app holds it on.

The results confirm or replace the device-dependent assumptions in §6.1, §11.2 and §12. Record each as *(proved)* with the SDK version and device, here and, where it is generic Connect IQ knowledge, in the playbook's reference.

### 18.4 Device checklist

Sideload with `make sideload` (`tools/sideload.sh`), each edition, and check on the watch:

- BACK never exits during play; it exits from the title and game-over screens.
- Long-press UP opens the menu and never kicks the ship as it does.
- Worst-case play (32 asteroids, split mode, all assists) stays at 18 fps or better.
- Late waves keep real time (§8.4): the development build's *Instruments*, *Frames*, show the wave cap and the time the last wave lost to the clamp (read with the page off while playing, §8.4); where the cap settles on each of the owner's watches is recorded here and in `docs/performance.md`.
- No visible stutter over a 5-minute session.
- Lite's locked rows and Premium's live ones both read correctly on the watch (§16.3).
- MIP: trails are acceptable and the palette is legible in sunlight.

### 18.5 Performance, measured and published

The playbook's rule for every project (`reference/performance.md`, *Every face: measured and published*), adapted to a game: on the owner's watches, the frame time as a distribution (median, 95th percentile, worst) split into update, collisions and drawing; the fps reached; peak memory; and the battery drain per 10 minutes of play against the watch idle on its own face. Published as `docs/performance.md`, and as a note in the product page's *Performance* section (`docs/index.html`, #34).

## 19. Risks and open questions

| Item | Status | Notes |
|---|---|---|
| Name and trademark | Settled | "Asteroids" is a trademark held by Atari, so the game is **Rockits** and the repository `garmin-rockits` (owner, 2026-12-11). A web search found no game of that name; the nearest are ROKiT Games, a publisher, and LeapFrog's RockIt Twist learning toys. No trademark search was made; get advice if in doubt. |
| Visual similarity to the original | Reviewed | The ship is a space shuttle in outline since 1.6 (§15.2). The §15.5 review gate passed on 2026-12-12; a lawyer's review is still recommended before the commercial release. |
| Two- and three-button touch watches | Open | §3.1 admits them, but nothing in §6 lets them kick or turn both ways. Left out until there are touch controls. |
| Long-press UP event sequence | Settled on the epix Pro; fēnix 7X to measure | On the epix Pro the UP press arrives at once and `onMenu` after about 0.6 s (§6.1, *(proved)*), so both kick-timing modes work as written (§6.5). |
| Two-button chords | Settled | DOWN + START locks the watch, so the shield chord is gone (§6.1, §10.3); it is also turning with DOWN while firing with START, in layouts C and D. Rotating while firing on other buttons is still to be measured. |
| Monkey C performance | M0, M3 | Per-frame drawing cost and O(n²) asteroid collisions. Grid fallback ready (§9.4). The waves' cap (§8.4) keeps a slow watch at real time meanwhile, with fewer rocks. |
| Accelerometer axes and thresholds | M0 | x across the face and y along it (§11.2, #30); the sign of y and the shake thresholds are still to measure. |
| VAT on sales | Open | Check the first sales report. |
| Repository licence | Settled | MIT, as in every other Garmin repository (owner, 2026-12-11). Everything is public, Premium included, so anyone may republish a Premium build under another name; accepted with the public Premium source (§17.5). |
| Premium source public | Accepted | Anyone can build and sideload Premium from the repository (§17.5). |
| Lite's teaser menu length | M3 | Seventeen locked rows and the controls' submenus may be too many; more submenus if so (§16.3). |
| Instinct (monochrome, small) | Later | May need its own palette and HUD layout. |

## 20. Milestones

Tracking follows the playbook (`reference/tracking.md`): the label taxonomy, a release and a backlog milestone per edition, a project board with Status `Pending` / `Parked` / `Progressing` / `Done`, the issue templates, and one issue per piece of work below.

| Milestone | Scope | Done when |
|---|---|---|
| M0. Settle and probe | The questions in §20.1. The development build's first instruments (§18.3) | Answers recorded; event sequences, timer jitter, frame cost and sensor axes recorded for each of the owner's watches |
| M1. Lite core | The repository in the §4.3 layout from the first commit, all three jungles and manifests (Premium empty), the `Makefile`, tracking, `build.yml` on GitHub-hosted runners; loop, ship (rotate, fire, kick), asteroids, splitting, waves and speed ramp, collisions, lives, score, pause menu, Settings menu with locked rows and About, high score; `make golden` | Playable on the watch at 18 fps or better; unit tests and goldens pass; CI green with its log read once |
| M2. Lite release | MIP palette and the display-type verdict, the product list, the title, launcher icons, store texts and imagery, `release.yml` and the `release` environment | §15.5 review gate passed; Lite published; `docs/performance.md` |
| M3. Premium subsystems | In order of risk: settings infrastructure (§16), shield, asteroid physics, tilt, shake, autopilot, self-hit. Lite frozen | Each subsystem passes its tests, its goldens and its device checklist items |
| M4. Premium release | Premium's icon with its mark, cover, store texts and imagery; priced at its first upload | Premium published |

### 20.1 Settle with the owner first

Before M1, in one round (playbook `new-face.md`, step 0, adapted):

1. ~~**The product name**~~ Rockits (2026-12-11), and with it the Premium `AppName` (`<Name> Premium`) and the repository's new name.
2. **The watch the owner wears** for on-wrist checks: the `Makefile`'s default `DEVICE` and the test reference.
3. **The display-type policy**, after building for one AMOLED and one MIP product and looking at both.
4. **Tracking**: the milestones, and whether the game gets an entry in `garmin-watch-faces`.
5. ~~**The repository's licence**~~ MIT (2026-12-11, §19).

## 21. Appendix A. Constants

All distances in R (screen radius), speeds in R/s, times in seconds unless marked.

### A.1 Loop

| Name | Value |
|---|---|
| Timer interval | 50 ms |
| `DT_CLAMP` | 0.1 |

### A.2 Ship

| Name | Value |
|---|---|
| `SHIP_R` | 0.06 |
| `KICK` | 0.18 |
| `VMAX` | 0.6 |
| Stop threshold | \|v\| < 0.004 |
| Flame after kick | 0.15 |
| Silhouette (§15.2) | (0, −1.2), (0.27, −0.75), (0.3, −0.05), (0.74, 0.67), and the last three mirrored, in units of `SHIP_R`, the nose up |
| `ROT_DELAY` | 0.15 |
| Rotation rate | N/2 steps per second |

### A.3 Bullets

| Name | Value |
|---|---|
| `BULLET_V` | 1.3 |
| `BULLET_R` | 0.014 |
| `MAX_BULLETS` | 4 |
| `MIN_SHOT` | 0.08 |
| `AUTOFIRE` | 0.22 |
| Lifetime | range / `BULLET_V` |
| Spawn offset | 1.2·`SHIP_R` along the heading |
| `SELF_ARM` | 0.12 |

### A.4 Input

| Name | Value |
|---|---|
| `SHORT_TAP` | 400 ms |
| Menu long press | about 0.6 s (firmware; 555 to 622 ms measured on the owner's epix Pro, §6.1) |

### A.5 Asteroids and waves

| Name | Value |
|---|---|
| Sizes | see §8.1 |
| Outline | 11 vertices, radius factor 0.72 to 1.05, spin −1 to 1 rad/s |
| Spawn distance | 1 + 0.95·r, aimed at radius 0.1 to 0.6 |
| Split spread | ±0.4 to 1.0 rad |
| `ghost` | 0.4 |
| Wave size | min(wave, cap); cap 8 (`Rocks.WAVE_MAX`) at a new game (§8.4) |
| Waves' cap: hold, drop | a wave that lost over 2 % of its time to `DT_CLAMP` holds the count, over 5 % one fewer, never below 1 |
| Waves' cap: least frames, buckets | 20 frames; 42 buckets of 5 ms, the last over 200 ms |
| Wave delay | 1.2 (first wave 0.5) |
| `SPEED_STEP` | 0.1 |
| `SPEED_CAP` | ((`SHIP_R` + 0.055)/`DT_CLAMP` − `VMAX` − 0.03)/0.38 ≈ 1.368 |

### A.6 Game

| Name | Value |
|---|---|
| Lives | 3 |
| Dying | 1.6 |
| Invulnerability | 2.5 after respawn, 1.5 at new game and wave restart |
| "WAVE n" message | 1.4 |

### A.7 Shield, autopilot, shake

| Name | Value |
|---|---|
| `SHIELD_R` | 0.095 |
| `SHIELD_LOOKAHEAD` | 0.2 |
| Shield flicker | last 0.4 s, period 0.08 s |
| Inverse masses (shield bounce) | large 0, medium 1, small 4; ship 1 |
| Auto-rotate horizon, margin | 2.5, 0.03 |
| Auto-shoot hit radius | 0.85·r + `BULLET_R` |
| Auto-thrust horizon, margin, interval, minimum gain | 0.9, 0.02, 0.35, 0.01 |
| Aim solver's near-linear bound ε on \|A\| ([aimSolution](#b4-aimsolution)) | 1e-6 |
| Miss-distance horizon | 2.0 |
| Shake | 25 Hz, 1.5 g, 3 alternating peaks (2 reversals), 0.8 s window, 2 s refractory |

### A.8 Tilt

| Name | Value |
|---|---|
| Roll deadzone, full | 4°, 22° |
| Pitch deadzone, full | 5°, 22° |
| Turn period at full roll | 1.6 s |
| Thrust at full pitch down | 0.55 R/s² |
| Brake at full pitch up | 0.9 R/s² (*Nose up* brake) |
| Fire while pitched up | every 0.22 s, `AUTOFIRE` (*Nose up* fire) |
| Filter τ | 0.12 |

### A.9 Lite fixed values

layout A, steer buttons, thrust kick, kickTiming release, headings 32, shake off, fireMode single, range 1.5, selfShoot off, autoMode on, autoShoot off, autoRotate off, autoThrust off, shield off (*Auto-shield*), asteroids on, astHits pass, difficulty speed, drag arcade. Auto mode on is what Lite's menu shows, Premium's default (§16.3); with every assist off, Auto-shield included, and no autopilot or shield in Lite, no assist acts.

## 22. Appendix B. Algorithms

Pseudocode. p and v are positions and velocities; `·` is the dot product.

### B.1 segHit

Point-to-segment distance for swept bullets.

```
segHit(a, b, c, rr):
  d = b − a;  L2 = d·d
  t = L2 > 0 ? clamp(((c − a)·d) / L2, 0, 1) : 0
  q = a + t·d − c
  return q·q < rr²
```

### B.2 contactTime

First time relative motion reaches distance R, or none.

```
contactTime(p, v, R):
  c = p·p − R²;  if c ≤ 0: return 0          already in contact
  b = p·v;       if b ≥ 0: return none       moving apart
  disc = b² − (v·v)·c;  if disc < 0: return none   passes wide
  return (−b − √disc) / (v·v)
```

### B.3 predictHit

Does a bullet at q with velocity w pass through asteroid a within its life?

```
predictHit(q, w, life, a):
  p = a.pos − q;  v = a.vel − w
  t = v·v > 0 ? clamp(−(p·v)/(v·v), 0, life) : 0
  g = p + v·t
  return g·g < (0.85·a.r + BULLET_R)²
```

### B.4 aimSolution

Lead angle in the ship frame (bullets inherit ship velocity).

```
aimSolution(a):
  p = a.pos − ship.pos;  u = a.vel − ship.vel;  B = BULLET_V
  A = u·u − B²;  Bq = 2(p·u);  C = p·p
  if |A| < ε: t = Bq < 0 ? −C/Bq : none
  else: disc = Bq² − 4AC; if disc < 0: none; t = smallest positive root
  aim = p + u·t
  θ = atan2(aim.x, −aim.y)
  return step = round(θ/(2π)·N) mod N
```

When the rock is as fast as a bullet, A is zero and the equation is linear. The bound ε = 1e-6 (A.7) is one value in the watch's `Solver.interceptTime` and the simulator's `aimSolution`: the watch's 32-bit `Float` holds about seven significant digits, so near B² = 1.69 neighbouring values are 2⁻²³ ≈ 1.2e-7 apart, and a much smaller bound, such as the simulator's 1e-9 until 1.28, would take only an exact zero as linear on the watch.

### B.5 missDistance

Closest-approach gap over the next 2 s for a candidate ship velocity s.

```
missDistance(a, s):
  p = a.pos − ship.pos;  v = a.vel − s
  t = v·v > 0 ? clamp(−(p·v)/(v·v), 0, 2) : 0
  return |p + v·t| − SHIP_R − 0.9·a.r
```

### B.6 Impulse

Used for shield bounce and asteroid-asteroid bounce.

```
n = (b.pos − a.pos)/|b.pos − a.pos|
vn = (b.vel − a.vel)·n
if vn < 0:
  j = −2·vn / (ia + ib)
  a.vel −= j·ia·n;  b.vel += j·ib·n
  cap both speeds
pen = (ra + rb) − |b.pos − a.pos|
a.pos −= n·pen·ia/(ia + ib);  b.pos += n·pen·ib/(ia + ib)
```

### B.7 Shake detector

```
peaks = 0; lastSign = 0; first = −1
for each sample i with |s_i| ≥ 1.5 g:
  if sign(s_i) ≠ lastSign:
    if peaks == 0: first = i
    peaks += 1; lastSign = sign(s_i)
    if peaks ≥ 3 and (i − first)/25 ≤ 0.8: shake (unless within 2 s of the last one)
```