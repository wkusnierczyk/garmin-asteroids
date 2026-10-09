# Wrist Asteroids. Design

Status: Ready to build  
Version: 1.0  
Date: 2026-10-10  
Owner: Wacek  
Platform: Garmin Connect IQ device app, Monkey C  
Reference simulator: https://claude.ai/artifact/BQ87RViffBSD9gAHwnt752

"Wrist Asteroids" is a working title. See [Risks and open questions](#19-risks-and-open-questions) before naming the store listing.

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
17. [Build variants and gating](#17-build-variants-and-gating)
18. [Testing and validation](#18-testing-and-validation)
19. [Risks and open questions](#19-risks-and-open-questions)
20. [Milestones](#20-milestones)
21. [Appendix A. Constants](#21-appendix-a-constants)
22. [Appendix B. Algorithms](#22-appendix-b-algorithms)

## 1. Overview

A vector-style Asteroids game for round Garmin watches. The ship sits at the centre, rotates in fixed heading steps, fires bullets and moves by impulse "kicks". Asteroids drift in from the rim, split when shot, and wrap around the round screen antipodally.

The design was developed and tuned in a browser simulator (link above). That simulator models the Connect IQ timer loop, the firmware input events and every mechanic in this document. **The constants in this document are authoritative.** The simulator is the behavioural reference: when this document is silent, match the simulator.

### 1.1 Goals

- A playable, fair game on the wrist at 20 fps, driven by the 50 ms Connect IQ timer.
- Controls that work on 5-button watches without a touchscreen. Touch and tilt are additions, not requirements.
- Two store listings from one repository: a free **Lite** build and a paid **Premium** build, separated at compile time.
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
| Controls | Layout B fixed, buttons only | Layout A or B, tilt and tap, shield chord |
| Thrust | Kick on tap, arcade drag | Kick timing, all three drag modes, thrust can be turned off |
| Weapons | Range 1.5 R | Range ½, 1, 1.5 or 2 R, optional self-hit |
| Waves | More asteroids and faster | Same, plus shake to restart the wave |
| Asteroid vs asteroid | Pass through (as in the arcade original) | Pass through, bounce or split |
| Ship protection | None, contact kills | Shield with duration, recharge, trigger and bounce settings |
| Assists | None | Auto-shoot, auto-rotate, auto-thrust |
| Settings | None (no phone settings, no Settings menu item) | Phone settings and an on-watch Settings menu |
| Persisted | High score | High score and settings |
| Heading steps | 32 | 16, 32 or 64 |

Lite's fixed values are listed in [Appendix A](#21-appendix-a-constants), table A.9.

Monetization facts already established: the merchant account is set up from Switzerland with CHF payouts, and Garmin takes 15% of the pre-tax price. Still open: how VAT is handled (check the first sales report).

## 3. Target devices

### 3.1 Requirements

- **Lite:** device app support, 5 buttons (LIGHT, UP, DOWN, START, BACK) or a touchscreen, round display. Target as many devices as memory allows, including older ones that cannot buy paid apps.
- **Premium:** the same, plus Garmin Pay purchase support. Tilt and shake need the accelerometer data listener (`Sensor.registerSensorDataListener`, API 3.0.0 and later). On devices without it, hide the tilt and shake settings.

### 3.2 Display classes

| Class | Examples | Notes |
|---|---|---|
| AMOLED | Fenix 8, Epix, Venu | Full redraw at 20 fps is clean. Check backlight and brightness limits per device. |
| MIP | Fenix 7, FR955, Instinct (monochrome) | Slow pixel response leaves visible trails at 20 fps. Use the high-contrast palette. Instinct needs its own check. |

The reference resolutions are 454 px (AMOLED) and 260 px (MIP). All geometry is in units of the screen radius R, so other sizes scale automatically.

### 3.3 Device list

To be fixed in milestone M0 from the [hardware probes](#183-hardware-probes). Start with one AMOLED and one MIP device that are physically available, then widen.

## 4. Architecture

### 4.1 Principles

- **Update and render are separate.** `update(dt)` changes state; `render(dc)` only reads it. Thrust, drag and every later mechanic change only the update step.
- **Time comes from `System.getTimer()`, not from tick counting.** The 50 ms timer jitters. `dt` is measured, then clamped to `DT_CLAMP` = 0.1 s, which is the worst frame time the tunnelling budget allows.
- **No allocation per frame.** Asteroids, bullets and particles live in preallocated pools of parallel `Float` arrays with a live count, so the garbage collector never pauses play.
- **Trig by table.** Sine and cosine for heading steps come from precomputed tables. `Math.sin` and `Math.cos` are used only in setup, in tilt and in the autopilot.
- **Pure core.** Collision maths, wrap, impulse, shake detection and the autopilot solvers are pure functions with no `Dc` or Toybox state, so they can be unit-tested and compared against the simulator.

### 4.2 Game loop

```
onShow:   timer.start(method(:onTick), 50, true); lastMs = System.getTimer()
onTick:   now = System.getTimer(); dt = min((now - lastMs) / 1000.0, DT_CLAMP); lastMs = now
          game.update(dt); WatchUi.requestUpdate()
onUpdate: renderer.draw(dc, game)
onHide:   timer.stop(); stop sensor listener
```

Keep the backlight on while playing by calling `Attention.backlight()` from the tick at a low rate (for example once per second). On API 3.2.1 and later it accepts a brightness level.

### 4.3 Proposed source layout

```
source/
  App.mc              AppBase: lifecycle, initial view, settings change hook
  GameView.mc         View: timer, onUpdate → Renderer
  GameDelegate.mc     BehaviorDelegate: raw key, tap and menu events → Input
  Input.mc            bindings, held state, kick timing, chord detection call-out
  Game.mc             state machine, update(dt), waves, scoring, lives
  World.mc            pools for asteroids, bullets, particles
  Physics.mc          integrate, wrap, drag, kick, speed cap
  Collide.mc          circle tests, swept test, contactTime, impulse
  Render.mc           vector drawing, HUD, overlays
  Trig.mc             heading tables for 16, 32 and 64 steps
  Rng.mc              seeded random, so wave layouts can be reproduced in tests
  PauseMenu.mc        Menu2: Resume, Restart, Settings (premium), Quit
  tier/               twin definitions, one pair per gated seam (§17)
resources/            shared strings, drawables, icons
resources-premium/    settings.xml, properties.xml
test/                 (:test) unit tests for the pure core
monkey-lite.jungle    excludes (:premium)
monkey-premium.jungle excludes (:lite)
manifest-lite.xml     lite app ID, lite device list
manifest-premium.xml  premium app ID, premium device list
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

32 asteroids is a hard bound: a wave has at most 8 large asteroids, and each large one can produce at most 4 small ones. Splits conserve that bound in every collision mode.

## 6. Input

### 6.1 Firmware event model

The game listens to raw events rather than BehaviorDelegate's semantic callbacks. On touch watches, a swipe maps to `onBack` and a tap to `onSelect`, so semantic callbacks would let a stray swipe fire or rotate.

| Event | Use |
|---|---|
| `onKeyPressed(key)` | Sets held state, fires the first rotation step or shot, starts kick timing |
| `onKeyReleased(key)` | Clears held state, completes a short-tap kick |
| `onKey(key)` | Returns `true` for every bound key. This is what stops BACK from falling through to `onBack` and closing the app. |
| `onMenu()` | Long-press UP, about 1 s. Opens the pause menu. |
| `onTap(click)` | Premium tilt mode: fire. Title and game-over screens: start. |

LIGHT is handled by the firmware and never reaches the app.

**Validate on hardware (M0):** whether `onKeyPressed` and `onKeyReleased` are delivered for all five buttons, the exact event sequence for a long UP press (some firmware may withhold the UP press until release), and whether two buttons pressed together arrive as two independent presses.

### 6.2 Bindings

The game logic reads actions, never physical keys. A binding table maps key codes to actions per layout.

| Button | Layout A | Layout B (default, Lite) |
|---|---|---|
| START (`KEY_ENTER`) | Fire | Rotate ↻ |
| BACK (`KEY_ESC`) | Rotate ↻ | Fire |
| DOWN | Rotate ↺ | Rotate ↺ |
| UP | Kick on tap, hold 1 s for menu | Kick on tap, hold 1 s for menu |
| LIGHT | System | System |

Held state is stored per action: `turn = held[ROT_R] − held[ROT_L]`. A new action means one more enum value and one more table entry per layout.

### 6.3 Rotation

- A press rotates one step immediately, so taps give precise single steps.
- After the button has been held for `ROT_DELAY` = 0.15 s, rotation continues at N/2 steps per second, which is one full turn every 2 s at any step count.
- Holding both rotate buttons gives turn = 0. That otherwise dead chord is the premium [shield chord](#103-triggers).

### 6.4 Fire

- A press fires at once if fewer than `MAX_BULLETS` = 4 are in flight and at least `MIN_SHOT` = 0.08 s have passed since the last shot.
- Holding fire repeats every `AUTOFIRE` = 0.22 s. Autofire also makes chorded play easier: hold fire with one finger and steer with the other.

### 6.5 Kick timing on UP

UP does two things: a short tap kicks, and a long press opens the menu. They have to be told apart.

| Mode | Behaviour | Cost |
|---|---|---|
| On short release (default, Lite) | Store the press time. On release, kick if the press lasted less than `SHORT_TAP` = 400 ms. | Input lag equal to the tap length, about 100 ms |
| On press, undo on menu (premium option) | Kick on press and remember the velocity change. If `onMenu` arrives before release, subtract it. | The ship drifts for up to 1 s before the menu opens. The game pauses, so this is tolerable. |

If the firmware turns out to withhold the UP press until release, both modes become "kick on release" automatically, and a plain `onKey(KEY_UP)` is a clean tap signal.

### 6.6 Touch

Premium tilt mode uses a screen tap to fire. On the title and game-over screens a tap starts a game in both builds. In the pause menu, Menu2 handles touch natively.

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

Each frame, in order: rotation, autopilot (premium), tilt thrust or brake (premium), drag, position += v·dt, wrap with margin `SHIP_R`.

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

- A wave has min(2 + wave, 8) large asteroids.
- When the field is clear, the next wave starts after 1.2 s. The first wave starts 0.5 s into a new game.
- "WAVE n" shows for 1.4 s.
- Speed ramp ("More and faster", the default and the Lite behaviour): `speedMul = min(1 + 0.1·(wave − 1), SPEED_CAP)`, where

```
SPEED_CAP = ((SHIP_R + r_small)/DT_CLAMP − VMAX − 0.03) / v_small_max ≈ 1.37
```

  This is reached at wave 5. Beyond it, difficulty can only grow through things that do not affect per-frame motion. The count cap is the only such lever in v1.

- "More asteroids" (premium option) keeps speedMul = 1.
- The score at the start of each wave is stored as `waveScore`, for the shake restart (§12).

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

Premium only. In Lite there is no shield and contact kills.

### 10.1 Settings

| Setting | Values | Default |
|---|---|---|
| Duration | Off, 1 s, 2 s, Permanent | 2 s |
| Recharge | 2, 4, 8 s | 4 s |
| Trigger | Auto, Chord, Both | Auto |
| Bounce | Rigid ship, By mass | By mass |

Recharge and Trigger apply only to timed shields. Bounce applies whenever the shield exists.

### 10.2 States

```
ready ──trigger──► active ──duration elapsed──► recharging ──recharge elapsed──► ready
Permanent: always active.   Off: never active.
```

A collision while recharging kills. Respawn and a new game reset the shield to ready.

### 10.3 Triggers

**Auto.** Each frame, for every asteroid, solve the time t at which the relative motion first reaches the shield contact distance `SHIELD_R` + 0.9·r ([contactTime](#b2-contacttime)). If any t < `SHIELD_LOOKAHEAD` = 0.2 s, activate. The lookahead must be longer than `DT_CLAMP`, or a fast contact can land between two frames before the shield is up. Because the test uses relative velocity, rocks that will pass wide or are moving away do not waste the shield. With self-hit on, armed own bullets are included.

**Chord.** Pressing both rotate buttons activates the shield. The first of the two presses has already rotated one step, so if the second arrives within `CHORD_MS` = 150 ms, that step is undone. Validate on hardware that two simultaneous presses are delivered (§6.1).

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

Angles are in degrees, relative to the neutral attitude captured when a game starts (nobody holds a watch flat while reading it).

```
band(v, dz, full) = 0 if |v| ≤ dz, else sign(v) · min(1, (|v| − dz)/(full − dz))

turn rate   = band(roll, 4°, 22°)  · N/1.6 steps/s       (accumulated; heading stays quantized)
pitch down  = band(pitch, 5°, 22°) > 0 → v += 0.55 · p · dir · dt
pitch up    = band(pitch, 5°, 22°) < 0 → |v| ← max(0, |v| − 0.9 · |p| · dt), direction kept
```

- Roll sets a turn rate, not a heading. The heading stays on the step table, so aiming matches button mode, and the deadzone stops sensor noise from making the ship creep.
- Pitch-up brakes towards zero and stops there, so the ship can come to a full stop. This solves the inexact-stop problem of quantized kicks.
- Sensor values pass a low-pass filter with τ = 0.12 s.
- The flame length scales with thrust.
- In tilt mode the rotate buttons stay active, and tap fires.
- The autopilot treats tilt roll outside the deadzone as manual steering (§13).

### 11.2 Sensor on the device

- Register the accelerometer listener when a game starts and unregister it on pause, game over and exit.
- Derive roll and pitch from the gravity vector: roll = atan2(a_y, a_z), pitch = atan2(−a_x, √(a_y² + a_z²)). **Axis signs and orientation are device-specific; confirm them in M0.**
- Viewing angle limits useful tilt. Full effect at 22° keeps the screen readable.

## 12. Shake to restart

Premium only. Shaking the watch restarts the current wave with a new random layout.

### 12.1 Detection

Input: lateral acceleration at 25 Hz with gravity removed (high-pass, for example the sample minus a low-pass with τ ≈ 0.5 s).

```
Count sign reversals among samples with |a| ≥ 1.5 g.
Shake = 3 reversals within 0.8 s.
After a shake, ignore further shakes for 2 s.
```

Counting reversals, not peak force, is what separates a shake from a hard flick: a flick can peak at 2.4 g but has one reversal.

### 12.2 Restart semantics

- Clear asteroids, bullets and particles. Recentre the ship with zero velocity.
- Restore the score to `waveScore`, so reshuffling cannot farm points.
- Lives lost during the wave stay lost.
- Respawn the same wave number at the same speedMul with new random spawn points.
- 1.5 s of invulnerability.
- Ignored on the title screen, in menus and while the ship is exploding.

### 12.3 Device notes

- The listener must run in button mode too while shake is enabled, and stop on pause.
- In tilt mode the shake jolts the tilt reading. Freeze tilt input from the first above-threshold sample until the detector decides.
- Check that shaking does not also trigger firmware wrist gestures, and log real shake and play samples in M0 to tune the thresholds.

## 13. Autopilot

Premium only. Three independent assists, all off by default. Each steps aside while the player steers manually (a rotate button held, or tilt roll outside the deadzone). They are separate settings on purpose: auto-rotate turns toward a threat to shoot it, and from that heading a kick would close the gap, so auto-thrust holds back. Combined, auto-rotate effectively decides what auto-thrust can do.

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

Only when the ship can move, the shield is not active, and at least 0.35 s have passed since the last automatic kick:

1. Find the asteroid with the earliest hull contact within 0.9 s (margin 0.02).
2. Compare the closest-approach gap over the next 2 s with the current velocity and with one forward kick added ([missDistance](#b5-missdistance)).
3. Kick only if the gap widens by more than 0.01 R. The ship can only kick forward, so this is the whole decision.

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

| State | Behaviour |
|---|---|
| Title | Demo asteroids drift. START or tap starts a game. BACK is not consumed, so the app exits. Shows the build (LITE or PREMIUM). |
| Play | Full input and simulation. Long-press UP opens the menu. |
| Dying | 1.6 s explosion. Asteroids keep moving. Inputs are ignored. Then respawn at the centre with 2.5 s of invulnerability (the ship blinks), or go to Over. |
| Over | Shows the score and the high score. START or tap plays again, BACK exits. |
| Menu | Menu2 pushed over the game; the timer is stopped. Items: Resume, Restart, Settings (premium only), Quit. BACK resumes. |

- A new game: score 0, 3 lives, wave 0, ship at the centre heading up, 1.5 s invulnerability.
- Scoring: 20, 50 and 100 points for large, medium and small asteroids shot by the player. Collision splits score nothing.
- High score: stored with `Application.Storage` under its own key, per app. Lite and Premium are separate apps, so each keeps its own.
- Quit pops the root view, which exits the app.

## 15. Rendering

### 15.1 Style

Vector lines on black. Line width W/190 on AMOLED (about 2.4 px at 454) and 2 px on MIP. Enable `Dc.setAntiAlias(true)` where available (API 3.2.0 and later). The glow in the simulator is not reproducible on the device; do not try.

| Element | AMOLED | MIP |
|---|---|---|
| Asteroids | #E6EFFF | white |
| Ship | white | cyan |
| Flame | #FFB24A | orange (#FFAA00) |
| Bullets | white | yellow |
| HUD text | #C9D4E0 | white |
| Dim text, lives, recharge arc | #7D8A99 | grey (#AAAAAA) |
| Accent (title, shield, menu highlight) | #79E2EE | cyan |

### 15.2 Shapes

- **Ship:** polygon (0, −1.25), (−0.82, 0.9), (0, 0.5), (0.82, 0.9), scaled by `SHIP_R` and rotated by θ.
- **Flame:** (−0.38, 0.62), (0, L), (0.38, 0.62) with L = uniform(1.35, 1.75), times (0.75 + 0.45·thrust) when driven by tilt.
- **Bullets:** filled circles of radius max(1.5 px, `BULLET_R`·s).
- **Particles:** small squares fading over 0.3 to 1.0 s. Bursts: 5 + 2·size per asteroid destroyed, 18 for the ship, 3 for each shield or bullet impact.

### 15.3 HUD

| Item | Position | Size |
|---|---|---|
| Score | centred, y = 0.13·W | 0.085·W |
| Spare lives (ship icons) | centred row at y = 0.88·W, spacing 0.06·W | 0.022·W |
| "WAVE n" | centre + 0.2·W | 0.06·W |
| Title "ASTEROIDS", build label above, prompt below | centred | see simulator |

Spare lives show lives − 1 while playing, because the ship on screen is one of them.

### 15.4 Feedback

Vibration via `Attention.vibrate`: a short pulse (about 20 ms) per kick, a longer one (about 160 ms) when the ship is hit.

## 16. Settings

Premium only. Lite has no settings resources at all.

### 16.1 Properties

Store each setting as an integer list property, defined in `resources-premium/settings.xml`, so it appears in the Connect IQ phone app. The on-watch Settings item in the pause menu edits the same properties. Read them at start and in `onSettingsChanged()`.

| Key | Values (first is index 0) | Default | Depends on |
|---|---|---|---|
| layout | A, B | B | |
| steer | buttons, tilt | buttons | hidden without accelerometer |
| thrust | off, kick | kick | |
| kickTiming | release, press | release | thrust = kick |
| headings | 16, 32, 64 | 32 | |
| shake | off, on | on | hidden without accelerometer |
| range | 0.5, 1, 1.5, 2 R | 1.5 | |
| selfShoot | off, on | off | |
| autoShoot | off, on | off | |
| autoRotate | off, on | off | |
| autoThrust | off, on | off | ship can move |
| shield | off, 1 s, 2 s, permanent | 2 s | |
| recharge | 2, 4, 8 s | 4 s | timed shield |
| shieldTrigger | auto, chord, both | auto | timed shield |
| bounce | rigid, mass | mass | shield not off |
| asteroids | on, off | on | |
| astHits | pass, bounce, split | bounce | asteroids on |
| difficulty | count, speed | speed | |
| drag | none, light, arcade | arcade | ship can move |

### 16.2 Applying changes

- Changing the heading count remaps the current heading: h ← round(h·N_new/N_old) mod N_new.
- Changing the shield settings resets the shield to ready.
- Turning asteroids off clears the field and stops waves. Turning them back on starts a wave after 0.5 s.
- When the ship can no longer move (thrust off and button steering), zero its velocity and recentre it.

## 17. Build variants and gating

### 17.1 Pattern

The same as Matrix Time: one repository, two jungle files, and twin definitions of each gated symbol.

- Every gated symbol has two definitions with the same name: one annotated `(:lite)`, one `(:premium)`.
- `monkey-lite.jungle` sets `excludeAnnotations = premium`; `monkey-premium.jungle` sets `excludeAnnotations = lite`.
- The Lite definitions are stubs with the same interface, so the shared game code never branches on the tier, and premium code is absent from the Lite binary.

The build fails closed:

| Mistake | Result |
|---|---|
| An exclusion missing | Both definitions compile → redefinition error |
| Both annotations excluded | Symbol undefined → compile error |
| Exclusions swapped | **Compiles cleanly.** Caught only by the CI check in §17.4. |

Do not gate with a `const PREMIUM` flag tested in `if` statements. Whether dead branches are stripped depends on the optimizer level, and both paths would still have to compile against each other. Annotate classes or modules where the compiler allows it, otherwise each function.

### 17.2 Seams

| Seam | Lite definition | Premium definition |
|---|---|---|
| `Tier` | `NAME = "lite"` | `NAME = "premium"` |
| `Config` | Constants from Appendix A.9 | Reads `Application.Properties` |
| `Shield` | `update` no-op, `isActive` false, `onChord` false | §10 |
| `Autopilot` | `step` no-op | §13 |
| `AsteroidPhysics` | `collide` no-op (pass through) | §9.4 |
| `SelfHit` | `check` no-op | §9.5 |
| `Motion` | No sensor listener; roll and pitch 0; no shake | §11 and §12 |
| `MenuItems` | Resume, Restart, Quit | Resume, Restart, Settings, Quit |

Shared and ungated: the game loop, input bindings, kick thrust, drag, wrap, waves and speed ramp, ship, bullet and asteroid collisions, scoring, rendering, the pause menu shell and the high score.

### 17.3 Per-build files

| | Lite | Premium |
|---|---|---|
| Manifest | `manifest-lite.xml`, lite app ID | `manifest-premium.xml`, premium app ID |
| Resources | `resources/` | `resources/` + `resources-premium/` (settings, properties) |
| Devices | widest set that fits in memory | devices with purchase support |
| Permissions | none beyond the default | sensor access only if the platform requires it for the accelerometer |

### 17.4 CI

- Build both jungles for at least one AMOLED and one MIP device, at the same type-check strictness as Matrix Time.
- Run the unit tests in both builds.
- **Swapped-exclusion check:** a test in each build asserts `Tier.NAME` matches the jungle being built, and a script checks that each built manifest carries its own app ID.
- Fail the build on any compiler warning about unused gated symbols.

## 18. Testing and validation

### 18.1 Unit tests

`(:test)` functions for the pure core, with golden values taken from the simulator:

- wrap: crossing, margin, no double flip on the next frame
- `segHit`, `contactTime`, `predictHit`, `aimSolution`, `missDistance` (Appendix B)
- impulse: momentum and the head-on Δv table in §10.4; asteroid-asteroid with masses r²
- kick: cap, Newtonian deadband, press-then-undo restores velocity exactly
- drag: frame-rate independence (one 0.1 s step equals two 0.05 s steps)
- speed ramp and `SPEED_CAP` value
- shake detector: a 5 Hz shake at 2.2 to 3 g passes, a single 2.4 g flick fails, the refractory window holds
- heading remap between 16, 32 and 64 steps

### 18.2 Simulator parity

Use a seeded random generator so a wave layout can be reproduced. For a fixed seed and scripted inputs, positions after N frames should match the reference simulator within floating-point tolerance. If they differ, the document governs; update the simulator.

### 18.3 Hardware probes

Milestone M0 builds a throwaway probe app that logs, on each target device:

1. Every input event with timestamps: press, release, `onKey`, `onMenu`, for each button, short and long presses, and two-button chords.
2. Timer intervals over a minute at 50 ms, idle and with a full redraw.
3. Frame cost: time for 32 asteroid outlines, the HUD and 4 bullets.
4. Accelerometer samples: axis orientation at known tilts, shaking, flicking, normal wrist play.
5. Backlight behaviour while the app holds it on.

The results confirm or replace the device-dependent assumptions in §6.1, §11.2 and §12.

### 18.4 Device checklist

- BACK never exits during play; it exits from the title and game-over screens.
- Long-press UP opens the menu and never kicks the ship as it does.
- Worst-case play (32 asteroids, split mode, all assists) stays at 18 fps or better.
- No visible GC stutter over a 5-minute session.
- MIP: trails are acceptable and the palette is legible in sunlight.
- Battery: note the drain per 10 minutes of play.

## 19. Risks and open questions

| Item | Status | Notes |
|---|---|---|
| Name and trademark | Open | "Asteroids" is a trademark held by Atari. Do not use it as the store name, and replace the on-screen "ASTEROIDS" title with the final product name. Get advice if in doubt; this is not legal advice. |
| Long-press UP event sequence | M0 | Decides the kick-timing implementation (§6.5). |
| Two-button chords | M0 | Needed for the shield chord and for rotating while firing. |
| Monkey C performance | M0, M3 | Per-frame drawing cost and O(n²) asteroid collisions. Grid fallback ready (§9.4). |
| Accelerometer axes and thresholds | M0 | Tilt control law and shake detector assume a gravity-vector model. |
| VAT on sales | Open | Check the first sales report. |
| Lite memory budget on older devices | M2 | Decides the Lite device list. |
| Instinct (monochrome, small) | Later | May need its own palette and HUD layout. |

## 20. Milestones

| Milestone | Scope | Done when |
|---|---|---|
| M0. Hardware probes | Probe app (§18.3) | Event sequences, timer jitter, frame cost and sensor axes recorded for each target device |
| M1. Lite core | Loop, ship (rotate, fire, kick), asteroids, splitting, waves and speed ramp, collisions, lives, score, pause menu, high score | Playable on device at 18 fps or better; unit tests pass |
| M2. Lite release | Both jungles in CI with stub seams, MIP palette, device list, icons, store assets, final name | Lite published |
| M3. Premium subsystems | In order of risk: settings plumbing, shield, asteroid physics, tilt, shake, autopilot, self-hit | Each subsystem passes its tests and device checklist items |
| M4. Premium release | Store listing, price, promo codes | Premium published |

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
| Menu long press | about 1 s (firmware) |
| `CHORD_MS` | 150 ms |

### A.5 Asteroids and waves

| Name | Value |
|---|---|
| Sizes | see §8.1 |
| Outline | 11 vertices, radius factor 0.72 to 1.05, spin −1 to 1 rad/s |
| Spawn distance | 1 + 0.95·r, aimed at radius 0.1 to 0.6 |
| Split spread | ±0.4 to 1.0 rad |
| `ghost` | 0.4 |
| Wave size | min(2 + wave, 8) |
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
| Miss-distance horizon | 2.0 |
| Shake | 25 Hz, 1.5 g, 3 reversals, 0.8 s window, 2 s refractory |

### A.8 Tilt

| Name | Value |
|---|---|
| Roll deadzone, full | 4°, 22° |
| Pitch deadzone, full | 5°, 22° |
| Turn period at full roll | 1.6 s |
| Thrust at full pitch down | 0.55 R/s² |
| Brake at full pitch up | 0.9 R/s² |
| Filter τ | 0.12 |

### A.9 Lite fixed values

layout B, steer buttons, thrust kick, kickTiming release, headings 32, shake off, range 1.5, selfShoot off, autoShoot off, autoRotate off, autoThrust off, shield off, asteroids on, astHits pass, difficulty speed, drag arcade.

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
