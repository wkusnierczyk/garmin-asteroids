# How it works

Rockits is a rock-shooting arcade game for round Garmin watches: a Connect IQ device app in Monkey C,
with a free Lite edition, a paid Premium edition and a development build, all from this repository.
This page walks through the code that makes it run, in the order you need it to follow the next part:
the frame first, then the world, the rocks, the ship and the input, then Premium's subsystems, and last
how the code is tested and kept within the watch's limits.

[`design/DESIGN.md`](../design/DESIGN.md) governs what the game does, and its constants are
authoritative. This page explains how the code does it, and why a watch makes it look the way it does.
Where a section realises a part of the design, it links to it.

Every block of code here is quoted verbatim from a file of the repository, which a marker above it
names, and the text before it names the function. `make check` runs
[`tools/check-snippets.py`](../tools/check-snippets.py), which fails when a quoted block no longer
appears in its file, when a marker does not parse, and when a block in a programming language has no
marker; only diagrams and formulas, in plain, `text` or `mermaid` blocks, go unmarked. So the quotes
cannot drift from the code without the build saying so. Function names are given instead of line
numbers, which drift.

## Contents

1. [The constraints](#1-the-constraints)
2. [The shape of the program](#2-the-shape-of-the-program)
3. [The frame](#3-the-frame)
4. [Memory that never moves](#4-memory-that-never-moves)
5. [The round world](#5-the-round-world)
6. [Angles by table](#6-angles-by-table)
7. [Rocks from a seed](#7-rocks-from-a-seed)
8. [Waves and the speed budget](#8-waves-and-the-speed-budget)
9. [Splitting, and rock against rock](#9-splitting-and-rock-against-rock)
10. [The ship](#10-the-ship)
11. [Buttons become actions](#11-buttons-become-actions)
12. [The long UP](#12-the-long-up)
13. [Tilt and tap](#13-tilt-and-tap)
14. [Shake to restart](#14-shake-to-restart)
15. [The shield](#15-the-shield)
16. [The autopilot](#16-the-autopilot)
17. [Editions and seams](#17-editions-and-seams)
18. [Testing against the simulator](#18-testing-against-the-simulator)
19. [The watchdog and the device gate](#19-the-watchdog-and-the-device-gate)

## 1. The constraints

A watch is a small computer with an unusual set of limits, and most of the code's shape follows from
them. Keep these in mind; the sections below keep coming back to them.

| Limit | What it means here |
|---|---|
| The watchdog | The virtual machine stops an app whose single call runs more than a set number of bytecode instructions: 240,000 on most watches, 120,000 on the Forerunner 255 and 255S. A frame of the game is two calls, the timer's, which updates the game, and the view's `onUpdate`, which draws it; each is counted on its own, and the busiest of each has to fit. |
| Memory | A device app gets 512 KB or more on every listed watch, code included. |
| The timer | `Timer.Timer` fires every 50 ms at best, and it jitters. The game runs at 20 frames a second, and no two frames need be the same length. |
| Floating point | Monkey C's `Float` is 32 bits: about seven significant digits, which matters when the watch is compared with a simulator that counts in 64-bit doubles. |
| Input | Five buttons, each with firmware behaviour of its own: the firmware turns a long press of UP into an `onMenu` event, a long START opens the watch's own controls, some combinations are the watch's hot keys, and LIGHT never reaches the app. |

What the design records as *(proved)* was measured on the owner's watch, with the SDK version and the
date, rather than assumed from the documentation. Several of the choices below exist because a
measurement contradicted the documentation's reading.

## 2. The shape of the program

The app is a handful of classes with one job each. The view owns the clock, the delegate owns the
firmware's events, `Game` owns the state, and `Render` draws it.

```
App (source/App.mc)              makes the Game, the Input and the view
 ├─ GameView (GameView.mc)       the 50 ms timer; each tick: Game.update(dt), then requestUpdate
 │    └─ Render (Render.mc)       onUpdate: draws the Game, changes nothing
 └─ GameDelegate                 raw key, tap and menu events → Input
      └─ Input (Input.mc)        buttons → actions on the Game
Game (Game.mc)                   state machine, ship, waves, scoring; one update(dt) at a time
 ├─ World (World.mc)             rocks, bullets and particles in preallocated pools
 └─ the seams                    shield, autopilot, rock physics, self-hit, motion: Lite's no-ops
                                 (source/seams/) or Premium's (premium/source/), from Edition
```

Two rules hold the structure together ([design 4.1](../design/DESIGN.md#41-principles)). **Update and
render are separate**: `Game.update` never draws, and `Render.draw` never changes the game. And
**the core is pure**: the arithmetic of motion, collisions and prediction lives in modules with no
`Dc` and no Toybox state ([`source/core/`](../source/core/), and
[`premium/source/Solver.mc`](../premium/source/Solver.mc)), so a unit test can call it directly. `Game`
itself reads no clock, so a test can play a whole game by calling `update` with made-up frame lengths
([section 18](#18-testing-against-the-simulator)).

## 3. The frame

[`source/GameView.mc`](../source/GameView.mc) starts a repeating 50 ms timer in `onShow` and stops it
in `onHide`, so the game does not run while the pause menu covers it. Each tick measures the time since
the last one with `System.getTimer()`, rather than counting ticks, because the timer jitters. Then it
clamps that time and steps the game. `GameView.onTick`:

<!-- snippet: source/GameView.mc -->
```monkey-c
function onTick() as Void {
    var now = System.getTimer();
    var interval = now - _last;
    _last = now;
    var game = _app.game;
    var on = game.playing();
    game.motion.run(on, game.cfg);
    Touch.set(!on || game.cfg.tilt);
    if (on && _mayLight && now - _litAt >= LIGHT) {
        _litAt = now;
        _mayLight = Feedback.light();
    }
    if (!_shown) {
        game.timed(interval);
    }
    _shown = false;
    var dt = interval / 1000.0;
    game.update(dt < Physics.DT_CLAMP ? dt : Physics.DT_CLAMP);
    _app.probe.onFrame(interval, System.getTimer() - now);
    WatchUi.requestUpdate();
}
```

The clamp, `Physics.DT_CLAMP`, is 0.1 s. It is the longest step the game ever takes, and every speed
limit in the game is derived from it ([section 8](#8-waves-and-the-speed-budget)). A watch that stalls
for half a second does not throw the ship across the screen: the game slows down instead. The
interval also goes to `Game.timed`, which the waves' cap counts
([section 8](#the-cap-the-watch-sets)); not the first after the view shows again, which would hold the
gap of a pause.

The tick also does the frame's housekeeping. It starts or stops the accelerometer as play starts and
stops, switches the touch screen ([section 11](#11-buttons-become-actions)), and keeps the backlight
on once a second through `Feedback.light`, which reports whether the watch still allows it: one with
burn-in protection throws after about a minute, and the game stops asking.

`requestUpdate` asks the system to call the view's `onUpdate`, where `Render.draw` clears the screen
and draws everything again, on every screen: there is no dirty-rectangle bookkeeping. On AMOLED the
full redraw at 20 frames a second is clean; on the 64-colour MIP screens the slow pixels leave visible
trails, which the high-contrast palette keeps playable ([design 3.2](../design/DESIGN.md#32-display-classes)).

### The update order

`Game.update` runs one step in a fixed order ([design 7.3](../design/DESIGN.md#73-integration)), the
same as the browser simulator's, which the golden tests hold it to. First the wrist sensors and a
pending shake, then the ship (`Game.steer`: rotation, held fire, the autopilot, tilt, drag, motion and
wrap), then the timers, and then the rocks and bullets move. The collisions follow, and last the
clean-up: the pools are compacted, the sparks move, and `advance` runs the explosion's clock and the
next wave. `Game.update` from the collisions on:

<!-- snippet: source/Game.mc -->
```monkey-c
// Fragments born from here on sit past these and take no part in this frame.
var count = w.rocks;
hitRocks(count);
if (active) {
    shield.update(self, dt, count);
    if (shield.isActive()) {
        shield.collide(self, count);
    } else if (invT <= 0.0) {
        hitShip(count);
    }
}
rockPhysics.collide(self, count);
if (state == PLAY && cfg.selfShoot) {
    selfHit.check(self);
}
w.compact();
w.moveParticles(dt);
advance(dt);
```

```mermaid
flowchart LR
    A[motion and shake] --> B[steer the ship] --> C[move rocks and bullets]
    C --> D[bullets hit rocks] --> E[shield or ship hit] --> F[rock against rock]
    F --> G[own bullets] --> H[compact the pools] --> I[particles] --> J[advance: respawn, next wave]
```

`count` is taken once, before any collision. A rock split in this frame adds its fragments past
`count`, so they take no part in the rest of the frame: they cannot be hit by the bullet that made
them, nor bounce off their sibling on the frame they are born. `shield`, `rockPhysics` and `selfHit`
are seams ([section 17](#17-editions-and-seams)): in Lite each is an object whose methods do nothing.

## 4. Memory that never moves

The design asks for no allocation per frame ([design 4.1](../design/DESIGN.md#41-principles)). Monkey C
frees an object by reference counting, as soon as the last reference to it goes: the SDK's
[*Objects and Memory*](https://developer.garmin.com/connect-iq/monkey-c/objects-and-memory/) page,
`doc/docs/Monkey_C/Objects_and_Memory.html` in the SDK. So there is no collector to pause play, and the
garmin-playbook measured per-glyph allocation in a watch face's draw at 1.1 % of the frame
(`reference/performance.md`).

The rule stands as the code's choice. The pools, most of what play holds, are made once at their full
size, so the device gate's worst-case scene measures them full, and a frame's work is arithmetic on arrays. Every rock, bullet and
particle lives in pools made when the app starts: parallel arrays of plain values, one per field, with a
live count. `World`, the rocks' fields:

<!-- snippet: source/World.mc -->
```monkey-c
var rocks as Number = 0;
var ax as Array<Float> = floats(ROCK_SLOTS);
var ay as Array<Float> = floats(ROCK_SLOTS);
var avx as Array<Float> = floats(ROCK_SLOTS);
var avy as Array<Float> = floats(ROCK_SLOTS);
var arot as Array<Float> = floats(ROCK_SLOTS);
var aspin as Array<Float> = floats(ROCK_SLOTS);
var aghost as Array<Float> = floats(ROCK_SLOTS);
var asize as Array<Number> = numbers(ROCK_SLOTS);
var aseed as Array<Number> = numbers(ROCK_SLOTS);
var adead as Array<Boolean> = flags(ROCK_SLOTS);
```

Parallel arrays rather than a `Rock` object per rock: an object per rock would be made at every split
and freed at every hit, and the pools keep the rocks' memory the same from the first frame to the
last.

Adding to a pool writes at index `rocks` and counts up. Removing is two steps: a hit only marks a rock
`adead`, and `World.compact`, once per frame, copies the live rocks down over the dead ones, keeping
their order. The arrays have 48 slots for at most 32 live rocks, because a frame's fragments sit past
the live rocks while the rocks they came from still hold their slots
([design 5.3](../design/DESIGN.md#53-pools)).

The same rule reaches into small places. The vibration patterns are built on first use and kept.
`Feedback.kick`:

<!-- snippet: source/Feedback.mc -->
```monkey-c
function kick() as Void {
    if (_kick == null) {
        _kick = [new Attention.VibeProfile(50, 20)] as Array<Attention.VibeProfile>;
    }
    Attention.vibrate(_kick as Array<Attention.VibeProfile>);
}
```

`ShipShape.flame` rewrites two values of one array instead of making a new one each frame, and `Render`
turns the score into text only when it changes. Some allocation is left, outside the frame's routine: a
new score's text, and two shake detectors each time play resumes (`Motion.run`).

## 5. The round world

The screen is a circle, and the game's coordinates follow it. The origin is the centre, one unit is the
screen's radius R, and y points down, as on screen ([design 5.1](../design/DESIGN.md#51-coordinates)).
Every distance and speed in the game is in R, so a 260-pixel screen and a 454-pixel one play the same
game; only `Render` multiplies by the pixel size.

A rectangular wrap would leave four corners that no one can see. So an object leaving the circle comes
back at the opposite point, keeping its velocity: it leaves at angle θ and re-enters at θ + π
([design 5.2](../design/DESIGN.md#52-antipodal-wrap)).

```
            leaves here
                 ●  →
           .-''''''''-.
         /              \
        |       +        |      the position is mirrored through the centre
         \              /       and pulled just inside the rim:
           '-.______.-'             p ← −p · 0.995 · lim / |p|
              →  ●
       comes back here, same velocity
```

The whole rule is one multiplier on the position. `Physics.wrapFactor`:

<!-- snippet: source/core/Physics.mc -->
```monkey-c
// Antipodal wrap: what an object at squared distance d2 from the centre has its position
// multiplied by: 1 inside the limit, and past it the factor that puts it just inside on the
// far side, so that it cannot flip back on the next frame.
function wrapFactor(d2 as Float, margin as Float) as Float {
    var lim = 1.0 + margin;
    if (d2 <= lim * lim) {
        return 1.0;
    }
    return -0.995 * lim / Math.sqrt(d2).toFloat();
}
```

It takes the squared distance, so the common case, an object inside the circle, costs a comparison
and no square root. The margin is the object's own radius, so a rock disappears fully before it
reappears. The 0.995 puts the object just inside the limit on the far side; at exactly the limit it
would wrap back on the next frame. `World.moveRocks` goes further and skips the call for a rock within
the screen, which most are.

One consequence is worth knowing: every straight line through the centre is a closed loop of length
2 R. A bullet with a range of 2 R, fired from a ship at rest at the centre, comes back to it, which is
what Premium's self-hit option is about.

### Bullets that move further than a rock is wide

A bullet travels 1.3 R a second, about 0.065 R a frame, more than the radius of a small rock. A test
of its position alone would let it pass through. So each bullet keeps its previous position too, and
the test is of the segment between the two ([design 9.2](../design/DESIGN.md#92-bullets-are-swept)).
On the frame a bullet wraps, that segment spans the screen, so the test falls back to the position
alone. `World.bulletHits`:

<!-- snippet: source/World.mc -->
```monkey-c
function bulletHits(b as Number, x as Float, y as Float, rr as Float) as Boolean {
    if (bwrapped[b]) {
        var dx = bx[b] - x;
        var dy = by[b] - y;
        return dx * dx + dy * dy < rr * rr;
    }
    return Physics.segHit(bpx[b], bpy[b], bx[b], by[b], x, y, rr);
}
```

`Physics.segHit` finds the point of the segment nearest the rock's centre by projecting onto it, and
compares squared distances, so it needs no square root either:

<!-- snippet: source/core/Physics.mc -->
```monkey-c
function segHit(ax as Float, ay as Float, bx as Float, by as Float,
        cx as Float, cy as Float, rr as Float) as Boolean {
    var dx = bx - ax;
    var dy = by - ay;
    var l2 = dx * dx + dy * dy;
    var px = ax - cx;
    var py = ay - cy;
    if (l2 > 0.0) {
        var t = -(px * dx + py * dy) / l2;
        if (t >= 1.0) {
            px = bx - cx;
            py = by - cy;
        } else if (t > 0.0) {
            px += t * dx;
            py += t * dy;
        }
    }
    return px * px + py * py < rr * rr;
}
```

Every collision in the game is a circle against a circle, or a segment against a circle. The drawn
outlines are never tested ([design 9](../design/DESIGN.md#9-collisions)).

## 6. Angles by table

The ship turns in fixed steps, 32 of them in Lite, so the sine and cosine of every heading can be
worked out once. [`source/core/Trig.mc`](../source/core/Trig.mc) makes the tables when the app starts,
and no frame calls `Math.sin` for a heading. `Headings`:

<!-- snippet: source/core/Trig.mc -->
```monkey-c
function initialize(steps as Number) {
    count = steps;
    dx = Sines.table(steps, 0.0);
    // -cos(a) is sin(a - a quarter turn).
    dy = Sines.table(steps, -Sines.TWO_PI / 4);
}

// h brought into 0 .. count - 1.
function wrap(h as Number) as Number {
    var m = h % count;
    return m < 0 ? m + count : m;
}
```

A heading is an integer `h`, and its direction is `(dx[h], dy[h])`. Angles run clockwise from straight
up, so the direction of an angle a is (sin a, −cos a), which is why the second table starts a quarter
turn back. A step back from heading 0 gives a negative `h`, and `%` of a negative number is negative, so
`wrap` adds `count` back.

For the angles that are not headings, a rock's rotation (`arot`, which its spin advances) and a
spark's direction, `Trig.SIN` holds 256
steps of a whole turn. 256 is a power of two, so an angle in steps wraps with a mask, `& Trig.MASK`,
instead of a division, and the cosine of step i is `SIN[(i + QUARTER) & MASK]`.

The tables are made by a module of their own, `Sines`, for a reason that only shows at run time: a
module variable whose first value comes from a function of the same module compiles, and then fails
with a Circular Dependency Error when the app starts (SDK 9.3.0).

## 7. Rocks from a seed

No two rocks look alike, and no rock's outline is stored
([design 8.2](../design/DESIGN.md#82-shape-and-spawn)). Each rock holds one integer, its seed, and its
eleven vertices are drawn again from it in every frame. That is also part of the game's originality:
its rocks are not a fixed set of shapes ([design 15.5](../design/DESIGN.md#155-originality)).

The random numbers come from [`source/core/Rng.mc`](../source/core/Rng.mc), a linear congruential
generator, x ← 1664525 x + 1013904223 mod 2³². A Monkey C `Number` is a 32-bit integer that wraps on
overflow, so the modulus costs nothing. `Rng`:

<!-- snippet: source/core/Rng.mc -->
```monkey-c
function draw() as Number {
    _state = _state * 1664525 + 1013904223;
    return _state;
}

// 0 <= x < 1.
function unit() as Float {
    return ((draw() >> 8) & 0xFFFFFF) / 16777216.0;
}
```

`unit` keeps 24 bits, which is exactly what a 32-bit `Float` holds, so every value it returns is
exact. Being seeded matters for the tests: the golden tests seed the watch's generator and the browser
simulator's with the same number, and the same wave comes out of both
([section 18](#18-testing-against-the-simulator)).

The game keeps two generators. `rng` lays out the waves, the splits and the rocks' seeds; `fx` is for
what only shows, the sparks of an explosion. A change to how sparks are drawn then never moves a rock,
and never breaks a golden test.

### Drawing an outline

`Render.drawRocks` steps the rock's seed through the same recurrence once per vertex and takes 8 of its
bits as the vertex's share of the radius, 0.72 to 1.05. The rotation and the radius are folded into one
sine and one cosine per rock, so each vertex is six multiplications and four additions from the
unrotated direction tables `Outline.DX` and `Outline.DY`, and no sine of its own. `Render.drawRocks`, the loop over one rock's
vertices:

<!-- snippet: source/Render.mc -->
```monkey-c
for (var k = 0; k < Outline.VERTICES; k++) {
    // Outline.next and Outline.share, written out: this runs for every vertex of
    // every rock in every frame.
    seed = seed * 1664525 + 1013904223;
    var f = 0.72 + ((seed >> 16) & 0xFF) * 0.0012941177;
    var x = cx + (ux[k] * cos - uy[k] * sin) * f;
    var y = cy + (ux[k] * sin + uy[k] * cos) * f;
    if (k == 0) {
        x0 = x;
        y0 = y;
    } else {
        dc.drawLine(x1, y1, x, y);
    }
    x1 = x;
    y1 = y;
}
dc.drawLine(x1, y1, x0, y0);
```

`Outline.next` and `Outline.share` say the same in named functions, and the loop writes them out
instead of calling them, as the comment says, because the loop runs for every vertex of every rock in
every frame: 352 times with 32 rocks on the screen. That is a choice the code makes in the few loops that
run that often, and nowhere else; the device gate, not a measurement of each such choice, is what shows
the frame fits ([section 19](#19-the-watchdog-and-the-device-gate)).

## 8. Waves and the speed budget

A wave brings min(wave, cap) large rocks: one in wave 1, one more each wave, up to eight, unless the
watch cannot keep up (below). They come in from just outside the rim, each aimed at a random point
0.1 to 0.6 R from the centre (`Game.spawnFromRim`). The next wave starts 1.2 s after the field is
clear ([design 8.3](../design/DESIGN.md#83-waves)). With the default difficulty, each wave is also
faster: the rocks' speeds grow by a tenth of their base speed per wave, up to a cap. `Rocks.speedMul`,
with the cap above it:

<!-- snippet: source/core/Rocks.mc -->
```monkey-c
const SPEED_STEP = 0.1;
// How fast the waves may get before the ship and a small rock could pass through each other
// in one clamped frame (7.4, 8.3): ((SHIP_R + 0.055) / DT_CLAMP - VMAX - 0.03) / 0.38.
const SPEED_CAP = 1.3684211;

// The most large rocks a wave brings: eight come to at most 32 small ones, the pool's bound (5.3).
const WAVE_MAX = 8;

// A wave brings one large rock more than the last, from one, up to the cap the watch's own frames
// set (8.3, 8.4), which is never above WAVE_MAX.
function waveSize(wave as Number, cap as Number) as Number {
    return wave < cap ? wave : cap;
}

// The speeds' multiplier in a wave. ramped is the difficulty "more and faster".
function speedMul(wave as Number, ramped as Boolean) as Float {
    if (!ramped) {
        return 1.0;
    }
    var mul = 1.0 + SPEED_STEP * (wave - 1);
    return mul < SPEED_CAP ? mul : SPEED_CAP;
}
```

The cap is not a matter of taste. Collisions are tested once per frame, so two objects closing fast
enough can pass through each other between two frames, and neither test sees them touch. The longest
frame is `DT_CLAMP`, so the budget is that the fastest pair, the ship at full speed and a small rock at
full speed, closes by less than their two radii in 0.1 s
([design 7.4](../design/DESIGN.md#74-speed-cap-and-tunnelling)):

```
(VMAX + v_small_max · speedMul) · DT_CLAMP  <  SHIP_R + r_small
(0.60 + 0.38 · speedMul) · 0.1              <  0.06 + 0.055
```

Every change of velocity in the game is followed by a cap that keeps to it: `Game.capShip` after a
kick, a tilt or a bounce, and `Game.capRock` after any bounce of a rock. A unit test
(`noPairCanPassThroughInOneFrame` in [`source/tests/PhysicsTest.mc`](../source/tests/PhysicsTest.mc))
checks the inequality for waves 1 to 29. The speed ramp stops at wave 5, and from there the
game gets harder only by having more rocks, up to wave 8.

### The cap the watch sets

The clamp has a cost. A frame longer than 0.1 s steps the game by 0.1 s all the same, so on a watch
whose frames run past it the game itself runs slower than real time, not only less smoothly. More rocks
make dearer frames: more pairs to test, more outlines to draw. So the game times its own frames, and
the waves stop growing where the watch no longer keeps up
([design 8.4](../design/DESIGN.md#84-the-cap-the-watch-sets)), with no table of watches.

[`source/core/Pace.mc`](../source/core/Pace.mc) keeps the intervals of the wave in progress in 42
buckets of 5 ms, made with the game, so a frame only adds one to a count. `Game.timed` hands it a frame
only while the game is in play and rocks are on the field, so the title, the game-over screen and the
pause between waves leave it alone. When the field is clear and the next wave is due, `Pace.end` works
out what the clamp cost the wave: the time each frame ran over 100 ms, summed, against the wave's time,
in per mille. That is the slowdown itself, so a few slow frames among many, from the timer's lateness
or the once-a-second backlight call, cost a fraction of a percent, while a crowd of rocks that pushes
every frame past the clamp costs tens of percent. `Pace.lost`, from the buckets' middles:

<!-- snippet: source/core/Pace.mc -->
```monkey-c
var total = 0;
var over = 0;
for (var b = 1; b < BUCKETS; b++) {
    var ms = b < BUCKETS - 1 ? b * STEP - STEP / 2 : (BUCKETS - 2) * STEP;
    total += _counts[b] * ms;
    if (ms > CLAMP) {
        over += _counts[b] * (ms - CLAMP);
    }
}
```

and the cap that figure sets:

<!-- snippet: source/core/Pace.mc -->
```monkey-c
static function nextCap(cap as Number, rocks as Number, lost as Number) as Number {
    if (lost > DROP) {
        return rocks > 1 ? rocks - 1 : 1;
    }
    if (lost > HOLD) {
        return rocks;
    }
    // The curve goes on: one rock more than this wave, if the cap held it.
    var more = rocks < Rocks.WAVE_MAX ? rocks + 1 : Rocks.WAVE_MAX;
    return cap > more ? cap : more;
}
```

`HOLD` is 20 per mille: a wave that lost more than 2 % of its time holds the next to its count. `DROP`
is 50: over 5 %, the next wave has a rock fewer. The cap lasts a game; `Game.newGame` resets it, and a
few cheap early waves find it again. No test reads a clock, so outside the cap's own tests, which feed
`Pace` fixed figures, no frame is counted, the cap stays at eight, and the golden values follow the
curve.

## 9. Splitting, and rock against rock

A bullet that hits a large or medium rock leaves two of the next size, each heading off to one side of
the way the parent was going ([design 8.2](../design/DESIGN.md#82-shape-and-spawn)). `Game.split`:

<!-- snippet: source/Game.mc -->
```monkey-c
function split(i as Number) as Void {
    var size = w.asize[i];
    w.adead[i] = true;
    w.burst(fx, w.ax[i], w.ay[i], 5 + size * 2, 0.35, 0.5);
    if (size >= Rocks.SMALL) {
        return;
    }
    var next = size + 1;
    var way = Math.atan2(w.avx[i], -w.avy[i]).toFloat();
    for (var side = -1; side <= 1; side += 2) {
        var a = way + side * rng.between(0.4, 1.0);
        var v = rng.between(Rocks.SPEED_MIN[next], Rocks.SPEED_MAX[next]) * speedMul;
        w.addRock(rng, next, w.ax[i], w.ay[i],
            Math.sin(a).toFloat() * v, -Math.cos(a).toFloat() * v, Rocks.GHOST);
    }
}
```

The parent is only marked dead; `World.compact` removes it at the end of the frame. The fragments start
at the same point, overlapping, so each gets a `ghost` time of 0.4 s during which other rocks pass
through it. Without it, in Premium's split mode, the two would collide on their first frame, split
again, and cascade. A wave has at most 8 large rocks, each of which can come to 4 small ones, so 32
live rocks is a hard bound in every mode.

### Rock against rock, in Premium

Lite's rocks pass through each other, as in the arcade original. Premium can make them bounce, or bounce
and split ([design 9.4](../design/DESIGN.md#94-asteroid-vs-asteroid-premium)), in
[`premium/source/RockPhysics.mc`](../premium/source/RockPhysics.mc). Every pair is tried in every
frame: with 32 rocks, 496 pairs. That makes it the heaviest loop in the game, and its inner loop is
written for it. `RockPhysics.collide`:

<!-- snippet: premium/source/RockPhysics.mc -->
```monkey-c
for (var j = i + 1; j < count; j++) {
    var rr = ri + radius[size[j]];
    var dx = ax[j] - ax[i];
    if (dx >= rr || dx <= -rr) {
        continue;
    }
    var dy = ay[j] - ay[i];
    var d2 = dx * dx + dy * dy;
    if (d2 >= rr * rr || d2 == 0.0 || dead[j] || ghost[j] > 0.0) {
        continue;
    }
    if (bounce(g, i, j, dx, dy, rr, d2) && g.cfg.rockHits == Config.SPLIT) {
        // After the bounce, so the fragments fly off the way it sent them.
        if (size[i] < Rocks.SMALL) {
            g.split(i);
        }
        if (size[j] < Rocks.SMALL) {
            g.split(j);
        }
        if (dead[i]) {
            break;
        }
    }
}
```

The arrays are copied into locals before the loop (`var ax = w.ax;` and so on), so the inner loop reads
a local rather than a member of another object 496 times over. Most pairs are far apart along x alone,
so the loop compares `dx` with the contact distance before it computes `dy` or any product. Only pairs that touch
reach `bounce`, and only there is a square root taken.

The bounce is an elastic impulse along the line between the centres, with mass proportional to r²: the
rocks are flat. `RockPhysics.bounce`:

<!-- snippet: premium/source/RockPhysics.mc -->
```monkey-c
// Their inverse masses, as shares of the two's sum.
var mi = rj * rj / (ri * ri + rj * rj);
var mj = 1.0 - mi;
var vn = (w.avx[j] - w.avx[i]) * nx + (w.avy[j] - w.avy[i]) * ny;
if (vn < 0.0) {
    var p = -2 * vn;
    w.avx[i] -= p * mi * nx;
    w.avy[i] -= p * mi * ny;
    w.avx[j] += p * mj * nx;
    w.avy[j] += p * mj * ny;
    // The one place where energy is not conserved: the speeds' budget comes first.
    g.capRock(i);
    g.capRock(j);
}
```

Only a closing pair (`vn < 0`) gets an impulse; a pair already moving apart is only pushed out of its
overlap. The impulse comes before the split, so the fragments fly off in the direction the bounce sent
their parent.

## 10. The ship

The ship moves by kicks: a fixed change of velocity along the heading, not a continuous thrust
([design 7.1](../design/DESIGN.md#71-kick-thrust)). One tap gives one known push. Each kick shows a flame for
0.15 s and buzzes the wrist, because a single impulse is otherwise easy to miss. `Game.push`, behind
`kick` and `kickToUndo`:

<!-- snippet: source/Game.mc -->
```monkey-c
private function push(undoable as Boolean) as Void {
    var wasX = vx;
    var wasY = vy;
    vx += Physics.KICK * headings.dx[h];
    vy += Physics.KICK * headings.dy[h];
    capShip();
    // Without drag, kicks in quantized directions can never cancel out exactly (7.2).
    if (cfg.tau == 0.0 && vx * vx + vy * vy < Physics.KICK * Physics.KICK / 4) {
        vx = 0.0;
        vy = 0.0;
    }
    if (undoable) {
        kickX = vx - wasX;
        kickY = vy - wasY;
    }
    flameT = FLAME;
    autoKick = false;
    Feedback.kick();
}
```

With no drag (Premium's *Newtonian* setting), headings in fixed steps mean two kicks in different
directions can never cancel exactly, and the ship would never stop. So a kick that leaves less than half
a kick's speed stops the ship, which a player reads as stopping. `undoable` records what this kick
added, for the long UP to take back ([section 12](#12-the-long-up)).

### Drag that does not depend on the frame rate

Drag is exponential decay with a time constant τ, 1.5 s by default
([design 7.2](../design/DESIGN.md#72-drag)). A multiplier per frame, such as `v *= 0.98`, would make the
glide depend on how many frames a second the watch manages. The factor for dt seconds is e^(−dt/τ), and
two steps of 0.05 s then give exactly one step of 0.1 s. `Physics.dragFactor`:

<!-- snippet: source/core/Physics.mc -->
```monkey-c
function dragFactor(dt as Float, tau as Float) as Float {
    return tau > 0.0 ? Math.pow(Math.E, -dt / tau).toFloat() : 1.0;
}
```

The test `dragDoesNotDependOnTheFrameRate` checks that identity.

### Turning in steps

A press turns the ship one step at once, so a tap gives a precise single step. Held on DOWN or BACK, a
rotate button keeps turning after 0.15 s, at a whole turn every 2 s whatever the number of steps
([design 6.3](../design/DESIGN.md#63-rotation)). The rate is fractional steps per frame, so the frames'
shares are added up in an accumulator and whole steps are taken from it. `Game.steer`:

<!-- snippet: source/Game.mc -->
```monkey-c
var turn = (heldRight ? 1 : 0) - (heldLeft ? 1 : 0);
if (turn != _lastTurn) {
    _holdT = 0.0;
    _rotAcc = 0.0;
    _lastTurn = turn;
}
// Only a direction held on DOWN or BACK keeps turning (6.3).
if (turn != 0 && (turn > 0 ? holdsRight : holdsLeft)) {
    _holdT += dt;
    if (_holdT > ROT_DELAY) {
        // A whole turn every 2 s, at any count of steps.
        _rotAcc += headings.count / 2 * dt;
        while (_rotAcc >= 1.0) {
            rotate(turn);
            _rotAcc -= 1.0;
        }
    }
}
```

Tilt steering and the autopilot's aim use the same pattern with accumulators of their own, so the
heading always stays on a step of the table.

## 11. Buttons become actions

The game listens to raw key events, `onKeyPressed` and `onKeyReleased`, rather than to
`BehaviorDelegate`'s meanings such as `onSelect` or `onNextPage`
([design 6.1](../design/DESIGN.md#61-firmware-event-model)). On a touch watch a swipe is also `onBack`
and a tap `onSelect`, so the meanings would let a stray swipe fire or turn the ship.
[`source/GameDelegate.mc`](../source/GameDelegate.mc) passes each event to
[`source/Input.mc`](../source/Input.mc) with the time, which makes `Input` testable without a watch:
a test calls `pressed(key, now)` with any time it likes.

`Input` never hands the game a key. It turns each key into an action by the button layout, and the game
reads only actions. A layout gives each of UP, START, DOWN and BACK one of four choices, and Premium has
four of them, A, B, C and D, each a preset the player can change
([design 6.2](../design/DESIGN.md#62-bindings)). `Layouts`:

<!-- snippet: source/Layouts.mc -->
```monkey-c
// A button's choices, the values of its setting in their order (turn left, turn right, thrust,
// fire), as Input's actions: LEFT 1, RIGHT 2, KICK 4, FIRE 3.
const CHOICES = [1, 2, 4, 3] as Array<Number>;

// Each preset's default, the choices of UP, START, DOWN and BACK.
const DEFAULTS = [
    [0, 1, 3, 2],
    [2, 1, 0, 3],
    [2, 3, 0, 1],
    [1, 3, 0, 2]
] as Array<Array<Number>>;
```

Each button's setting stores a choice, an index into `CHOICES`. A layout always has each choice on
exactly one button (#65): on the watch, `SettingsMenu.swap` gives the button that had a new choice the
stepped button's old one, and since the phone's flat list cannot do that, `PremiumConfig.whole` mends
a layout as the settings are read, the button whose value differs from the last read keeping it.
`PremiumConfig` reads the four of the current layout into `Config.buttons`, and Lite's `Config` has
layout A's defaults, fixed. Layout D,
for one, puts the right turn on UP and the left on DOWN, fire on START and the kick on BACK. In tilt and
tap mode there is no layout at all: one button levels, one fires, and the other two do nothing.
The two are never the same button (#69): `SettingsMenu.swap` swaps them as it swaps a layout's
buttons, its `peersOf` naming the settings that share the rule, and `PremiumConfig.apart` mends the
phone's change against the last read, as `PremiumConfig.whole` does a layout's.
`Input.actionAt`:

<!-- snippet: source/Input.mc -->
```monkey-c
private function actionAt(button as Number) as Number {
    if (button < 0) {
        return NONE;
    }
    var cfg = _g.cfg;
    if (cfg.tilt) {
        // No layout: the other two buttons do nothing, and thrust is by pitch alone. Fire first,
        // as the phone's settings would have it if the two were the same.
        return button == cfg.tiltFire ? FIRE : button == cfg.tiltLevel ? LEVEL : NONE;
    }
    var action = cfg.buttons[button];
    return action == KICK && !cfg.thrust ? NONE : action;
}
```

### Held state, and why each button holds differently

What a button does when held depends on the button, not on its action, because the firmware has
already claimed some long presses ([design 6.1](../design/DESIGN.md#61-firmware-event-model), measured
on the owner's watch). A long UP comes to the game as `onMenu` after about 0.6 s, and the game opens
its own menu. A long START opens the watch's controls menu and takes the screen. A long DOWN may be the player's Do Not Disturb hot key, but the
game still gets the key. So:

| Button | A turn, held | Fire, held |
|---|---|---|
| UP | one step, on the press | one shot; no autofire |
| START | one step, on the press | autofires |
| DOWN, BACK | keeps turning | autofires |

`Input` keeps which of the four buttons are down, and `Input.sync` works the game's held state out
from all of them: a turn is held while any of its buttons is, and keeps turning while one of those is
DOWN or BACK. A layout never has one action on two buttons
([design 6.2](../design/DESIGN.md#62-bindings), #65), but working it out from all four keeps `sync`
free of any assumption about the layout.

That a long START is the watch's is why Premium has *Fire* at *Continuous*
([design 6.4](../design/DESIGN.md#64-fire)): a press on the fire button switches continuous fire on,
and the next off. It is a latch, `Game.fireOn`, which the press toggles instead of holding fire, and
the frame reads it as one more held fire button, through the same `AUTOFIRE` gate as the others.
`Input.pressed`:

<!-- snippet: source/Input.mc -->
```monkey-c
if (action == FIRE && _g.cfg.continuousFire) {
    // A press switches continuous fire on, with a shot at once, and the next press off; on
    // any button that fires (6.4). Not while the ship is down. On UP it comes on at the
    // release of a short press, as the kick does: a long UP opens the menu, and must not
    // fire on the way.
    if (alive && _g.fireOn) {
        _g.fireOn = false;
    } else if (alive && key == WatchUi.KEY_UP) {
        _upFireAt = now;
    } else if (alive) {
        startFiring();
    }
    return true;
}
```

On UP the press only notes its time, and the release switches it on if the press was short and no
menu came in between (`release`, which the menu calls, forgets the time), the way a kick on UP tells a
tap from the menu ([section 12](#12-the-long-up)). Switched on at the press, a long UP would fire twice on its way to the
menu.

Because it is a held button, it goes where the held buttons go: `Game.clearHeld` clears it with
them, so the pause menu, a lost ship, a new game, a shake and a change of settings each switch it off,
and nothing else has to remember to.

### BACK, and leaving the app

An event handler that returns `false` passes the event on to the system, and for BACK the system's
answer is to close the app. In play the game keeps BACK; on the title and game-over screens it lets it
through, which is how the player leaves. The system asks `onBack` first and calls `onKey` for BACK only
if `onBack` said no, so both end in one place. `Input.back`:

<!-- snippet: source/Input.mc -->
```monkey-c
function back() as Boolean {
    var kept = _backInPlay || _g.playing();
    _backInPlay = false;
    return kept;
}
```

`_backInPlay` is set on BACK's own press. A BACK pressed in play is the game's even if the last life is
lost before the system asks about it, so a player firing with BACK does not close the app by losing.

### The touch screen

On a watch with a touch screen, a stray touch in play would do whatever the firmware maps it to. The
game turns touch off while a game is played, except in tilt and tap mode, whose fire is a tap
([design 6.6](../design/DESIGN.md#66-touch)). [`source/Touch.mc`](../source/Touch.mc) switches it, and
only ever turns it off and back to what the player had, never on against a player who turned it off.
It switches only while the game has the screen: called from the view's `onHide`,
`WatchUi.configureTouchEvents` threw on the owner's watch and quit the app *(proved)*.
`make check-touch` holds the code to that.

## 12. The long UP

UP does two things. A long press opens the menu, the only way to pause, and when the layout puts thrust
on UP, as B and C do by default, a short tap kicks. The firmware sends the press at once and `onMenu` only about 0.6 s later, so on the press the
game cannot know which one it is ([design 6.5](../design/DESIGN.md#65-kick-timing-on-up)). There are
two answers, a setting in Premium:

```
On release (default):   press ── t < 400 ms ──► release   kick on the release
                        press ── ~0.6 s ──► onMenu        no kick ever made

On press:               press: kick at once, remember what it added
                        ── ~0.6 s ──► onMenu: take back what is left of it
```

The first costs a tap's length of lag, about 100 ms. The second has none, but the ship drifts for about
0.6 s before the menu opens, and the menu then takes the kick back. What the kick added decays with
drag as the velocity does (`Game.steer` multiplies `kickX` and `kickY` by the same factor), so taking it
back leaves the velocity the ship would have had without it. `Input.pressed`, the kick:

<!-- snippet: source/Input.mc -->
```monkey-c
if (action == KICK) {
    if (alive && key != WatchUi.KEY_UP) {
        // Off UP, a kick is on the press: no other button has a long press to tell it from.
        _g.kick();
    } else if (alive && _g.cfg.kickOnPress) {
        _g.kickToUndo();
        _kicked = true;
    } else if (alive) {
        _upAt = now;
    }
    return true;
}
```

When the long press arrives, `Input.menu` takes back whatever the press did. In layouts A and D, UP
turns the ship, so the press that opens the menu turned it a step, and pausing must not change the
heading:

<!-- snippet: source/Input.mc -->
```monkey-c
function menu() as Boolean {
    if (!_g.playing()) {
        release();
        return true;
    }
    if (_kicked) {
        _g.undoKick();
    }
    // A turn on UP: the press that opens the menu has turned the ship a step, and pausing must
    // not. A shot it fired stays fired.
    if (_upTurned != 0) {
        _g.rotate(-_upTurned);
    }
    release();
    return true;
}
```

`release` lets go of every button as far as the game knows, because the menu takes the screen and the
game never sees those buttons' releases. `GameDelegate.onMenu` then turns touch on for the menu, before
it pushes the view, since the view's `onHide` is no place to do it.

## 13. Tilt and tap

Premium can be steered by tilting the wrist: roll turns the ship, tipping 12 o'clock away from you
thrusts, and tipping it toward you brakes or fires ([design 11](../design/DESIGN.md#11-tilt-steering)). It lives in
[`premium/source/Motion.mc`](../premium/source/Motion.mc).

### Two ways to read one sensor

The accelerometer has two interfaces, and the game uses both. `Sensor.registerSensorDataListener`
delivers every sample at 25 Hz, but its period is in whole seconds, one at least, so it hands them over
a second at a time. That suits finding a shake and is far too late to steer by. So tilt asks
`Sensor.getInfo().accel` for the newest sample in every frame. The listener stays registered while
tilting too: some watches leave the accelerometer off without one.

### Roll and pitch

Each angle is taken from the gravity vector against the other two axes, so that neither depends on
which way z points ([design 11.2](../design/DESIGN.md#112-sensor-on-the-device)). The design first took
the textbook formulas, roll from y and z and pitch from x; on the owner's watch that turned the ship on
pitch and thrust on a right roll *(proved)*. `Motion.sample`:

<!-- snippet: premium/source/Motion.mc -->
```monkey-c
function sample(x as Float, y as Float, z as Float) as Void {
    var g = Math.sqrt(x * x + y * y + z * z);
    if (g > 1.0 + JOLT || g < 1.0 - JOLT) {
        _hold = JOLT_HOLD;
    }
    if (_hold > 0.0) {
        return;
    }
    // Tilting right (3 o'clock down) turns right; tipping 12 o'clock away thrusts.
    var r = ROLL_SIGN * DEGREES * Math.atan2(x, Math.sqrt(y * y + z * z)).toFloat();
    var p = PITCH_SIGN * DEGREES * Math.atan2(y, Math.sqrt(x * x + z * z)).toFloat();
    if (_capture) {
        _capture = false;
        _neutralRoll = r;
        _neutralPitch = p;
    }
    rollTo = halfTurn(r - _neutralRoll);
    pitchTo = halfTurn(p - _neutralPitch);
}
```

Three details are in that function.

- **Levelling.** Nobody holds a watch flat while reading it. The angles are relative to a neutral
  attitude captured from the first reading after `capture()`: when a game starts, when tilt steering is
  turned on, and on every press of the level button.
- **Jolts.** A sample far from 1 g is the wrist being shaken or knocked, not tilted. For 0.4 s after
  one, the tilt keeps its last value, so shaking the watch to restart a wave does not also steer.
- **Filtering.** `sample` only sets where the angles are heading, `rollTo` and `pitchTo`. `Motion.update`
  moves the angles toward them each frame by a low-pass filter with a time constant of 0.12 s,
  1 − e^(−dt/τ) at a time, so it too is independent of the frame rate.

### The dead zone

An angle becomes a command through a band: nothing within the dead zone, so sensor noise does not make
the ship creep, then a linear rise to full effect at 22°, which keeps the screen readable.
`Motion.band`:

<!-- snippet: premium/source/Motion.mc -->
```monkey-c
static function band(value as Float, dead as Float, full as Float) as Float {
    var size = value < 0.0 ? -value : value;
    if (size <= dead) {
        return 0.0;
    }
    var share = (size - dead) / (full - dead);
    if (share > 1.0) {
        share = 1.0;
    }
    return value < 0.0 ? -share : share;
}
```

Roll through the band is a turn rate, not a heading: `Game.steer` adds it into an accumulator and turns
whole steps, so aiming is on the same steps as with buttons. Pitch through the band thrusts along the
heading when the nose goes down. When it goes up, the *Nose up* setting decides: brake, which shrinks
the speed toward zero and stops there, or fire, as a held fire button does. `Motion.drive`:

<!-- snippet: premium/source/Motion.mc -->
```monkey-c
if (p < 0.0 && g.cfg.noseFire) {
    // Nose up fires instead, as a held fire button does: the first shot at once, then at
    // the autofire rate; the ship slows by drag alone.
    g.fire(Game.AUTOFIRE);
} else if (p < 0.0) {
    // Braking shrinks the speed toward zero and stops there.
    var speed = Math.sqrt(g.vx * g.vx + g.vy * g.vy).toFloat();
    if (speed > 0.0) {
        var slower = speed + BRAKE * p * dt;
        var k = slower > 0.0 ? slower / speed : 0.0;
        g.vx *= k;
        g.vy *= k;
    }
}
```

The brake solves a problem the kicks cannot: in steps of heading, no combination of kicks brings the
ship exactly to rest, and the brake does. In tilt and tap mode a tap on the screen fires, through
`Input.tap`.

## 14. Shake to restart

Shaking the watch restarts the current wave with a new layout, in Premium
([design 12](../design/DESIGN.md#12-shake-to-restart)). The hard part is telling a shake from a flick:
a sharp flick of the wrist can peak as high as a shake. What a flick cannot do is reverse. So
[`premium/source/ShakeDetector.mc`](../premium/source/ShakeDetector.mc) counts peaks of alternating
sign: three above 1.5 g within 0.8 s is a shake, and a flick gives one. `ShakeDetector.feed`:

<!-- snippet: premium/source/ShakeDetector.mc -->
```monkey-c
function feed(a as Float) as Boolean {
    _i++;
    if (a < THRESHOLD && a > -THRESHOLD) {
        return false;
    }
    var sign = a > 0.0 ? 1 : -1;
    if (_peaks > 0 && _i - _last > WINDOW) {
        _peaks = 0;
    } else if (_peaks > 0 && sign == _sign) {
        return false;
    }
    var shaken = _peaks == 2 && _i - _previous <= WINDOW && _i >= _quietUntil;
    _previous = _last;
    _last = _i;
    _sign = sign;
    if (_peaks < 2) {
        _peaks++;
    }
    if (shaken) {
        _peaks = 0;
        _quietUntil = _i + REFRACTORY;
    }
    return shaken;
}
```

Time is counted in samples, `_i`, not read from a clock: the samples arrive a second's worth at a time,
so the clock would say when the batch came, not when the wrist moved. The window is 20 samples
(0.8 s at 25 Hz) and the refractory period after a shake 50 (2 s). Only the last two peaks' sample
numbers are kept, so the detector's memory does not grow however long the game runs.

Before `feed`, `feedRaw` removes gravity with a running mean, a high-pass filter of about 0.5 s.
`Motion` runs one detector for each axis of the watch's face, since a shake may go along either, with
one refractory period for the two.

Because the listener reports up to a second late, `Game.update` ignores a shake while the ship is
exploding and for a second after it comes back, so a shake made while dying does not restart the next
life's wave. The restart (`Game.restartWave`) puts the score back to what it was when the wave began,
so reshuffling a hard wave cannot farm points.

## 15. The shield

Premium's shield raises itself: there is no button for it
([design 10](../design/DESIGN.md#10-shield)). So it is an assist, *Auto-shield*, the fourth under
*Auto mode*, and with Auto mode off there is no shield ([section 16](#16-the-autopilot) has how;
#70). It is a small state machine in
[`premium/source/Shield.mc`](../premium/source/Shield.mc):

```mermaid
stateDiagram-v2
    [*] --> ready
    ready --> active: a contact is foreseen within 0.2 s
    active --> recharging: the duration is over
    recharging --> ready: the recharge is over
```

A permanent shield is always active, and an *Off* one never. A rock that touches the ship while the
shield recharges kills it. `Shield.update`:

<!-- snippet: premium/source/Shield.mc -->
```monkey-c
function update(g as Game, dt as Float, count as Number) as Void {
    var cfg = g.cfg;
    if (!cfg.timedShield()) {
        phase = cfg.shield == Config.PERMANENT ? ACTIVE : READY;
        return;
    }
    if (phase != READY) {
        left -= dt;
        if (left <= 0.0) {
            if (phase == ACTIVE) {
                phase = RECHARGING;
                left = cfg.recharge.toFloat();
                span = left;
            } else {
                phase = READY;
                left = 0.0;
            }
        }
    }
    if (phase == READY && imminent(g, count)) {
        raise(g);
    }
}
```

`imminent` asks, for every rock not shot in this frame, when the rock's motion relative to the ship
first reaches the shield's contact distance ([section 16](#16-the-autopilot) has the solver). It raises
the shield if any contact is less than 0.2 s away. Testing the distance alone would waste the shield on
rocks that pass wide or move away; the relative motion does not. The look-ahead has to be longer than
the longest frame, 0.1 s, or a fast rock could arrive between two frames before the shield is up.

While active, the shield bounces rocks off with the same impulse as rock against rock, using inverse
masses by size in the default *By mass* mode: a large rock does not budge and pushes the ship away, a
small one flies off fast
(`Shield.collide`, [design 10.4](../design/DESIGN.md#104-bounce)).

## 16. The autopilot

Premium has four assists, each its own setting
([design 13](../design/DESIGN.md#13-autopilot)): auto-shoot fires when a shot would hit, auto-rotate
turns toward the most urgent threat, auto-thrust kicks out of the way, and auto-shield is the shield
of [section 15](#15-the-shield). They act only while *Auto mode* is on, and keep their own settings
while it is off (#56, #70). As it comes, Auto mode is on, auto-shield at 2 s and the other three off.
`PremiumConfig` folds Auto mode into `cfg.autoShoot`, `cfg.autoRotate`, `cfg.autoThrust` and
`cfg.shield` as it reads the settings, so neither `Autopilot.step` nor `Shield.update` ever sees it:

<!-- snippet: premium/source/PremiumConfig.mc -->
```monkey-c
var auto = read("autoMode", 2) == 1;
autoShoot = auto && read("autoShoot", 2) == 1;
autoRotate = auto && read("autoRotate", 2) == 1;
autoThrust = auto && read("autoThrust", 2) == 1;
shield = auto ? SHIELDS[read("shield", 4)] : 0;
```

### The solvers

The assists, and the shield, rest on four pure functions in
[`premium/source/Solver.mc`](../premium/source/Solver.mc). Each works on a position p and a velocity v
relative to one of the two things that may meet, so the other sits still at the origin and the maths
is about a single point moving in a straight line.

| Function | Question | How |
|---|---|---|
| `contactTime` | When does it first come within r? | The smaller root of \|p + v t\|² = r² |
| `nearest2` | How close does it come within a horizon? | The time of closest approach, −(p·v)/(v·v), clamped to the horizon |
| `interceptTime` | When does a bullet fired now meet it? | The smallest positive root of \|p + u t\| = B t |
| `stepToward` | Which heading points at it? | `atan2`, rounded to the nearest step |

`Solver.contactTime` shows how cheap the questions can be made. It leaves as soon as the answer is
known: already touching, moving apart, or passing wide, each before any square root.

<!-- snippet: premium/source/Solver.mc -->
```monkey-c
function contactTime(px as Float, py as Float, vx as Float, vy as Float, r as Float) as Float {
    var c = px * px + py * py - r * r;
    if (c <= 0.0) {
        return 0.0;
    }
    var b = px * vx + py * vy;
    if (b >= 0.0) {
        return NEVER;
    }
    var v2 = vx * vx + vy * vy;
    var disc = b * b - v2 * c;
    if (disc < 0.0) {
        return NEVER;
    }
    return (-b - Math.sqrt(disc).toFloat()) / v2;
}
```

### Stepping aside

`Autopilot.step` runs each frame inside `Game.steer`, after the buttons' rotation. Every assist steps
aside while the player steers, with a rotate button held or the wrist rolled past the dead zone, so the
player can always take over. `Autopilot.step`:

<!-- snippet: premium/source/Autopilot.mc -->
```monkey-c
function step(g as Game, dt as Float, turn as Number) as Void {
    var cfg = g.cfg;
    if (turn != 0 || (cfg.tilt && g.motion.turnRate(g.headings.count) != 0.0)) {
        return;
    }
    if (cfg.autoRotate) {
        aim(g, dt);
    }
    if (cfg.autoShoot) {
        shoot(g);
    }
    if (cfg.autoThrust && cfg.canMove()) {
        escape(g);
    }
}
```

### Auto-rotate

`Autopilot.aim` picks the rock whose contact with the hull comes first within 2.5 s, the threat. Then
it asks where to aim to hit it. Bullets inherit the ship's velocity, so in the ship's frame a bullet
flies at `BULLET_V` in a straight line, and the rock moves at u relative to the ship. A bullet fired
now meets the rock at the time t when |p + u t| = B t. Squared, that is a quadratic in t.
`Solver.interceptTime`:

<!-- snippet: premium/source/Solver.mc -->
```monkey-c
function interceptTime(px as Float, py as Float, ux as Float, uy as Float, b as Float) as Float {
    var qa = ux * ux + uy * uy - b * b;
    var qb = 2 * (px * ux + py * uy);
    var qc = px * px + py * py;
    if (qa > -0.000001 && qa < 0.000001) {
        return qb < 0.0 ? -qc / qb : NEVER;
    }
    var disc = qb * qb - 4 * qa * qc;
    if (disc < 0.0) {
        return NEVER;
    }
    var root = Math.sqrt(disc).toFloat();
    var t1 = (-qb - root) / (2 * qa);
    var t2 = (-qb + root) / (2 * qa);
    if (t1 > 0.0 && (t2 <= 0.0 || t1 < t2)) {
        return t1;
    }
    return t2 > 0.0 ? t2 : NEVER;
}
```

When the rock is as fast as a bullet, `qa` is zero, within 1e-6 here and in the simulator
([design B.4](../design/DESIGN.md#b4-aimsolution)), and the equation is linear, so that case is solved
on its own. The aim point is p + u t, and `stepToward` rounds its direction to a heading step. `aim`
then turns toward that step the short way round, at the same rate as a held rotate button. Turning no
faster than the player could keeps the assist from playing the game for them. `Autopilot.aim`:

<!-- snippet: premium/source/Autopilot.mc -->
```monkey-c
var count = g.headings.count;
var diff = g.headings.wrap(Solver.stepToward(px + ux * t, py + uy * t, count) - g.h);
if (diff > count / 2) {
    diff -= count;
}
if (diff == 0) {
    _turnAcc = 0.0;
    return;
}
_turnAcc += count / 2 * dt;
while (_turnAcc >= 1.0 && diff != 0) {
    var one = diff > 0 ? 1 : -1;
    g.rotate(one);
    diff -= one;
    _turnAcc -= 1.0;
}
```

### Auto-shoot

Auto-shoot does not aim; it decides whether to pull the trigger. At most every 0.22 s, and with a
bullet free, `Autopilot.shoot` simulates a bullet fired now along the heading, with the ship's velocity
and the bullet's lifetime, and asks `nearest2` how close it would pass each rock. A rock counts if the
bullet would pass within 0.85 of its radius plus the bullet's, a little inside the real hit circle so that near misses do
not waste shots. A rock that a bullet already in flight will hit is skipped, so two shots are not spent
on one rock. `Autopilot.shoot`, the decision:

<!-- snippet: premium/source/Autopilot.mc -->
```monkey-c
for (var i = 0; i < w.rocks; i++) {
    if (willHit(w, i, x, y, vx, vy, life) && !covered(w, i)) {
        if (g.fire(Game.MIN_SHOT)) {
            _lastShot = g.t;
        }
        return;
    }
}
```

Auto-rotate and auto-shoot together make a gunner: one turns toward the threat, and the other fires once
the heading's step lines the shot up.

### Auto-thrust

The ship can only kick forward, along its heading. That makes the decision small: kick, or do not.
`Autopilot.escape` finds the rock whose contact comes first within 0.9 s, and compares how close it
would pass over the next 2 s with the ship's velocity as it is and with one kick added. It kicks only if
the kick widens the gap by more than 0.01 R, and not again for 0.35 s:

<!-- snippet: premium/source/Autopilot.mc -->
```monkey-c
private function escape(g as Game) as Void {
    if (g.shield.isActive() || g.t - _lastKick <= ESCAPE_INTERVAL) {
        return;
    }
    var i = threat(g, ESCAPE_HORIZON, ESCAPE_MARGIN);
    if (i < 0) {
        return;
    }
    var before = missDistance(g, i, 0.0);
    if (missDistance(g, i, Physics.KICK) > before + ESCAPE_GAIN) {
        g.kick();
        g.autoKick = true;
        _lastKick = g.t;
    }
}
```

`autoKick` makes `Render` draw that kick's flame orange instead of red, so the player sees which kicks
were the assist's. The steering assists, auto-rotate and auto-thrust, interact through the heading: auto-rotate turns toward a threat to
shoot it, and from that heading a kick would close the gap, so auto-thrust holds back. Combined,
auto-rotate decides what auto-thrust can do, which is why they are separate settings.

## 17. Editions and seams

One repository builds three apps: Lite, Premium, and a development build that carries both with a switch
between them ([design 17](../design/DESIGN.md#17-build-variants-repositories-and-gating)). Connect IQ
has no in-app purchase, so Premium is an app of its own with its own store listing, and its code must
not reach Lite's binary.

The separation is at compile time, by jungle. `monkey.jungle` holds what all three share; each build
adds a jungle of its own, last, which adds source paths and excludes annotations. `dev.jungle`:

<!-- snippet: dev.jungle -->
```text
project.manifest = manifest-dev.xml

base.sourcePath = $(base.sourcePath);premium/source;dev/source

# Appended, and this jungle last. Drops both editions' Edition modules; dev/source has its own.
base.excludeAnnotations = $(base.excludeAnnotations);lite;premium
```

Every edition-specific choice goes through one module, `Edition`, defined three times: in
[`source/edition/EditionLite.mc`](../source/edition/EditionLite.mc) with `(:lite)`, in
[`premium/source/EditionPremium.mc`](../premium/source/EditionPremium.mc) with `(:premium)`, and in
[`dev/source/EditionDev.mc`](../dev/source/EditionDev.mc) with `(:dev)`. Each build excludes the other
two annotations, so exactly one `Edition` is compiled. A jungle that forgets an exclusion compiles two,
and the build fails with a redefinition: the arrangement fails closed. Lite's `Edition`:

<!-- snippet: source/edition/EditionLite.mc -->
```monkey-c
(:lite)
module Edition {

    function isPremium() as Boolean {
        return false;
    }
```

<!-- snippet: source/edition/EditionLite.mc -->
```monkey-c
function shield() as NoShield {
    return new NoShield();
}

function autopilot() as NoAutopilot {
    return new NoAutopilot();
}
```

The seams are plain classes. `NoShield`, `NoAutopilot`, `NoRockPhysics`, `NoSelfHit` and `NoMotion`, in
[`source/seams/`](../source/seams/), have methods that do nothing; Premium's `Shield`, `Autopilot` and
the rest extend them and do the work. `Game` holds one of each, from `Edition`, and calls it every frame
without knowing which it has. Lite pays a call that returns at once, and carries no Premium code.

The development build's `Edition` answers by a switch, a property its pause menu toggles. This is why
the shared code never uses a `(:premium)` member: an annotation is decided at compile time, and the
switch could not reach it. `EditionDev`:

<!-- snippet: dev/source/EditionDev.mc -->
```monkey-c
function isPremium() as Boolean {
    return PropertyUtils.getChoice(SWITCH, 1, 2) == 1;
}
```

<!-- snippet: dev/source/EditionDev.mc -->
```monkey-c
function shield() as NoShield {
    return isPremium() ? new Shield() : new NoShield();
}
```

After the switch, `Game.rebuild` asks `Edition` for every seam again. Several checks back the
separation up: `make check-lite` builds Lite's release binary with and without the Premium and
development files and requires the two to be identical, and `make check-store` searches the store
binaries for any string of the development build's, or of Premium's in Lite's.

## 18. Testing against the simulator

### A pure core, and a game that reads no clock

The unit tests run in the Connect IQ simulator, through `make test`. They can test the arithmetic
directly because it is pure: `Physics.wrapFactor` or `Solver.interceptTime` take numbers and return
numbers, and a `ShakeDetector` is a small object a test feeds made-up samples to. And they can play whole games, because `Game` reads no clock and draws
nothing: a test makes a `Game`, sets a scene, and calls `update` with frame lengths of its choosing. The
frames' real times reach the game only through `Game.timed`, for the waves' cap, and a test of the cap
hands it figures of its own.
`Check.emptyGame`, in [`source/tests/Check.mc`](../source/tests/Check.mc), makes the usual starting
point:

<!-- snippet: source/tests/Check.mc -->
```monkey-c
function emptyGame(cfg as Config) as Game {
    var g = new Game(1);
    g.configure(cfg);
    g.newGame();
    g.w.clear();
    g.waveT = 1000.0;
    g.invT = 0.0;
    return g;
}
```

### Golden values from the browser simulator

A test that checks the code against values the code itself produced proves only that the code has not
changed. Rockits' behaviour was designed and tuned in a browser simulator,
[`design/simulator/rockits.html`](../design/simulator/rockits.html), and the watch is tested against
that simulator's output instead ([design 18.2](../design/DESIGN.md#182-golden-values-from-the-simulator)).

[`tools/make-golden.py`](../tools/make-golden.py) copies the simulator's page, appends a probe inside
its script, runs it in headless Chrome, and reads the results back from an attribute of the page. The
probe replaces the simulator's `Math.random` with the watch's generator, written again in JavaScript,
and silences what only shows. `tools/make-golden.py`, the start of `PROBE`:

<!-- snippet: tools/make-golden.py -->
```js
let seed = 0;
const draw = () => (seed = (Math.imul(seed, 1664525) + 1013904223) | 0);
rnd = (a, b) => a + ((draw() >> 8) & 0xFFFFFF) / 16777216 * (b - a);
burst = () => {};
buzz = () => {};
log = () => {};
```

`Math.imul` and `| 0` make JavaScript's doubles behave as 32-bit integers, so the two generators give
the same sequence. The probe then plays scripted games, a few hundred frames each, with presses, holds
and tilts at given frames, and writes the state every 25 frames (score, lives, wave, heading, shield
phase, the ship's position and velocity) and every rock every 100. The tool turns that into Monkey C modules of
constants, [`source/tests/Golden.mc`](../source/tests/Golden.mc) for Lite's scenarios and
[`premium/source/tests/PremiumGolden.mc`](../premium/source/tests/PremiumGolden.mc) for Premium's.
`GoldenPlay.run`, in [`source/tests/GoldenTest.mc`](../source/tests/GoldenTest.mc), plays the same
scripts on the watch's `Game` and compares.

The frame lengths are chosen with care. `tools/make-golden.py`:

<!-- snippet: tools/make-golden.py -->
```python
# Uneven, as the timer is, and not round: sums of round ones land exactly on the game's thresholds
# (0.22 s between shots), where the simulator's doubles and the watch's floats round apart and the
# same shot leaves a frame later.
DTS = [0.0503, 0.0517, 0.0611, 0.0489, 0.0987, 0.0531, 0.0693]
```

The simulator counts in 64-bit doubles and the watch in 32-bit floats, so positions are compared within
a tolerance, 0.0006 R, a tenth of a pixel. Counts, such as the score, the wave and the number of rocks,
must match exactly.

The simulator and the watch are two implementations of one design, so the golden tests catch a
mistake on either side. Here is the simulator's lead-angle solver, `aimSolution`, which
`Solver.interceptTime` and `Solver.stepToward` port:

<!-- snippet: design/simulator/rockits.html -->
```js
function aimSolution(a) {
  const px = a.x - G.sx, py = a.y - G.sy, ux = a.vx - G.vx, uy = a.vy - G.vy, B = BULLET_V;
  const qa = ux * ux + uy * uy - B * B, qb = 2 * (px * ux + py * uy), qc = px * px + py * py;
  let t;
  if (Math.abs(qa) < 1e-6) t = qb < 0 ? -qc / qb : NaN;
  else {
    const disc = qb * qb - 4 * qa * qc;
    if (disc < 0) return null;
    const s = Math.sqrt(disc), r = [(-qb - s) / (2 * qa), (-qb + s) / (2 * qa)].filter(x => x > 0);
    t = r.length ? Math.min(...r) : NaN;
  }
  if (!(t > 0)) return null;
  const ang = Math.atan2(px + ux * t, -(py + uy * t));
  return { idx: ((Math.round(ang / (2 * Math.PI) * N()) % N()) + N()) % N(), t };
}
```

When the design changes a behaviour, the simulator changes in the same pull request, and `make golden`
writes the constants again; `make check-golden` fails when they are stale. Where the two disagree, the
design decides which one is wrong.

## 19. The watchdog and the device gate

The watchdog is the limit a game is most likely to meet and least likely to notice: a frame that runs
too many instructions is stopped on the watch, but compiles, exports and passes its unit tests, since
the simulator does not enforce the limit on tests. The heaviest call is the timer's update of the worst
case of nearly everything at once: 32 rocks, four bullets, splitting rock physics, self-hit and every
assist. The ship is invulnerable in that scene, so its own collision with the rocks, 32 tests against
rock physics' 496 pairs, is the one part of a frame left out. That call needs 30 to 40 % of the 240,000
instructions most watches allow, and 60 to 70 % of the Forerunner 255's 120,000
([design 3.3](../design/DESIGN.md#33-device-list)). Run on the Forerunner 255 with half its limit, the
watchdog stops it in `RockPhysics.collide`.

The code's choices along the way have come up already: squared distances until a contact is found,
tables for the headings' sines, the early x test in the pair loop, locals for arrays, and calls written
out in the loops that run hundreds of times a frame. Elsewhere the code stays plain. None of these was
measured on its own; the gate is what shows that, together, the frame fits.

`make gate`, which is [`tools/device-gate.sh`](../tools/device-gate.sh), proves it on every push, in
CI. It picks the listed watch with the least watchdog, then the least memory, builds the development
build in a copy of the tree with Premium's costliest settings switched on, and sets that watch's limit
in its device definition to 75 % of its own:

<!-- snippet: tools/device-gate.sh -->
```bash
LIMIT=$(grep -oE '"watchdogCount": *[0-9]+' "$SIM" | grep -oE '[0-9]+$')
[ -n "$LIMIT" ] || { echo "No watchdogCount in $SIM."; exit 1; }
AT=$((LIMIT * BUDGET / 100))
```

The copy's `GameView` sets up the worst-case scene on its first frame (`Probe.worstCase`, in
[`dev/source/Probe.mc`](../dev/source/Probe.mc)) and holds it there: rocks shot away come back, spent
bullets fire again, and the ship cannot die, which is why its own collision is left out. The gate runs it in the simulator, waits for 100 frames
drawn with all 32 rocks, and fails on a watchdog stop, any other error, or memory in use above 75 % of
what the watch gives an app. Because the watchdog limits are ordered, passing on the weakest watch
covers the rest.

Speed is the one limit the simulator cannot measure. The development build's instruments
([`docs/development.md`](development.md#the-instruments)) show the frames' times, the input events and
the accelerometer on screens of their own, to read off the watch itself.
