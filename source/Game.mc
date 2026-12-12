import Toybox.Lang;
import Toybox.Math;


// The game: its state, and one step of it at a time (design/DESIGN.md, 7 to 9, 14). It draws
// nothing and reads no clock, so a test can play it. The order of a step is the browser
// simulator's, which the golden values hold it to (18.2).
class Game {

    static const TITLE = 0;
    static const PLAY = 1;
    static const DYING = 2;
    static const OVER = 3;

    static const LIVES = 3;
    static const DYING_TIME = 1.6;
    static const RESPAWN_INVULNERABLE = 2.5;
    static const START_INVULNERABLE = 1.5;
    static const WAVE_DELAY = 1.2;
    static const FIRST_WAVE_DELAY = 0.5;
    static const WAVE_MESSAGE = 1.4;
    static const ROT_DELAY = 0.15;
    static const MIN_SHOT = 0.08;
    static const AUTOFIRE = 0.22;
    static const FLAME = 0.15;
    static const TITLE_ROCKS = 4;
    static const LATE_SHAKE = 1.0;

    var w as World = new World();
    var cfg as Config;
    var headings as Headings;
    // rng lays out the waves; fx is for what only shows, so that drawing never moves a rock.
    var rng as Rng;
    var fx as Rng;

    var shield as NoShield;
    var pilot as NoAutopilot;
    var rockPhysics as NoRockPhysics;
    var selfHit as NoSelfHit;
    var motion as NoMotion;

    var state as Number = TITLE;
    var score as Number = 0;
    var best as Number = 0;
    var lives as Number = LIVES;
    var wave as Number = 0;
    var waveScore as Number = 0;
    var speedMul as Float = 1.0;
    // How many large rocks the next waves may have, which the watch's own frames decide (8.4).
    var pace as Pace = new Pace();

    // The ship: its heading step, position and velocity.
    var h as Number = 0;
    var sx as Float = 0.0;
    var sy as Float = 0.0;
    var vx as Float = 0.0;
    var vy as Float = 0.0;
    // What is left in the velocity of the last kick, for undoing it.
    var kickX as Float = 0.0;
    var kickY as Float = 0.0;
    // Tilt's thrust, 0 to 1, for the flame.
    var thrust as Float = 0.0;

    // Seconds since the game started, and the countdowns: below zero they are over.
    var t as Float = 0.0;
    var lastShot as Float = -9.0;
    var flameT as Float = 0.0;
    // Whether the last kick was the autopilot's, which sets it after the kick.
    var autoKick as Boolean = false;
    var invT as Float = 0.0;
    var deadT as Float = 0.0;
    var waveT as Float = FIRST_WAVE_DELAY;
    var waveMsgT as Float = 0.0;
    // While above zero, a shake is one made before the ship came back.
    private var _shakeT as Float = 0.0;

    // The held buttons, by action.
    var heldLeft as Boolean = false;
    var heldRight as Boolean = false;
    // Whether the button that holds each direction keeps turning (6.3).
    var holdsLeft as Boolean = false;
    var holdsRight as Boolean = false;
    var heldFire as Boolean = false;
    // Continuous fire is on (6.4): a fire button the game holds for the player, so it goes as the
    // held buttons go, on a pause, a lost ship, a new game, a shake or a change of settings.
    var fireOn as Boolean = false;
    private var _holdT as Float = 0.0;
    private var _rotAcc as Float = 0.0;
    private var _lastTurn as Number = 0;
    private var _tiltAcc as Float = 0.0;

    function initialize(seed as Number) {
        rng = new Rng(seed);
        fx = new Rng(seed ^ 0x5bd1e995);
        cfg = Edition.config();
        headings = new Headings(cfg.headings);
        shield = Edition.shield();
        pilot = Edition.autopilot();
        rockPhysics = Edition.rockPhysics();
        selfHit = Edition.selfHit();
        motion = Edition.motion();
        showTitle();
    }

    // The seams again, after the development build's switch between the editions.
    function rebuild() as Void {
        motion.run(false, cfg);
        shield = Edition.shield();
        pilot = Edition.autopilot();
        rockPhysics = Edition.rockPhysics();
        selfHit = Edition.selfHit();
        motion = Edition.motion();
        motion.capture();
        configure(Edition.config());
    }

    // Plays by other settings from here on (16.2).
    function configure(next as Config) as Void {
        var was = cfg;
        cfg = next;
        if (next.headings != was.headings) {
            headings = new Headings(next.headings);
            h = headings.remap(h, was.headings);
        }
        if (!next.canMove()) {
            sx = 0.0;
            sy = 0.0;
            vx = 0.0;
            vy = 0.0;
        }
        if (next.shield != was.shield || next.recharge != was.recharge) {
            shield.reset();
        }
        if (next.tilt && !was.tilt) {
            motion.capture();
        }
        if (next.rocks != was.rocks) {
            w.rocks = 0;
            waveT = FIRST_WAVE_DELAY;
            // The wave cut short decides nothing: the next is measured afresh (8.4).
            pace.start(0);
            if (state == TITLE) {
                showTitle();
            }
        }
        clearHeld();
    }

    function playing() as Boolean {
        return state == PLAY || state == DYING;
    }

    // A frame's interval in ms, which the view measures: it counts towards the cap on the waves while
    // a wave's rocks are on the field, the lost ship's explosion included (8.4).
    function timed(ms as Number) as Void {
        if (playing() && w.rocks > 0) {
            pace.frame(ms);
        }
    }

    // The title screen, with its drifting rocks.
    function showTitle() as Void {
        state = TITLE;
        w.clear();
        speedMul = 1.0;
        if (cfg.rocks) {
            for (var i = 0; i < TITLE_ROCKS; i++) {
                spawnFromRim();
            }
        }
    }

    function newGame() as Void {
        // The game this one replaces may have been a record.
        keepBest();
        w.clear();
        score = 0;
        waveScore = 0;
        lives = LIVES;
        wave = 0;
        speedMul = 1.0;
        pace.reset();
        h = 0;
        t = 0.0;
        lastShot = -9.0;
        waveMsgT = 0.0;
        _shakeT = 0.0;
        pilot.reset();
        resetShip();
        invT = START_INVULNERABLE;
        waveT = FIRST_WAVE_DELAY;
        clearHeld();
        motion.capture();
        state = PLAY;
    }

    // The score, if it is the best one. A game counts however it ends: the last life lost, Restart,
    // or the app left. Only a game in progress: the one over was counted as it ended, and a reset
    // since must not bring it back (14).
    function keepBest() as Void {
        if (playing() && score > best) {
            best = score;
            HighScore.save(best);
        }
    }

    // The best score as it stands: while a game is played, the game's score once it beats the stored
    // one, which is stored only when the game ends; on the title and game-over screens, the stored one
    // (14).
    function record() as Number {
        return playing() && score > best ? score : best;
    }

    // The best score over all games starts again, on the watch's Settings menu (14). The game under
    // the menu is not reset: its score is the best from now on, and raises it as it grows (owner).
    // With no game in progress, from the title or game-over screen, the best is 0: the game over
    // does not come back as the best.
    function resetBest() as Void {
        best = playing() ? score : 0;
        HighScore.save(best);
    }

    // The wave again with another layout (12.2). The score goes back to the wave's start, so that
    // reshuffling cannot farm points; lost lives stay lost.
    function restartWave() as Void {
        w.clear();
        resetShip();
        clearHeld();
        score = waveScore;
        if (cfg.rocks && wave > 0) {
            wave--;
            startWave();
        }
        invT = START_INVULNERABLE;
        waveT = WAVE_DELAY;
    }

    function clearHeld() as Void {
        heldLeft = false;
        heldRight = false;
        holdsLeft = false;
        holdsRight = false;
        heldFire = false;
        fireOn = false;
    }

    // One step of the heading, 1 clockwise or -1.
    function rotate(step as Number) as Void {
        h = headings.wrap(h + step);
    }

    // A shot along the heading, if one may leave: pause is the least time since the last.
    function fire(pause as Float) as Boolean {
        if (state != PLAY || w.bullets >= World.BULLETS || t - lastShot < pause) {
            return false;
        }
        var dx = headings.dx[h];
        var dy = headings.dy[h];
        w.addBullet(sx + dx * Physics.NOSE, sy + dy * Physics.NOSE,
            dx * Physics.BULLET_V + vx, dy * Physics.BULLET_V + vy, cfg.range / Physics.BULLET_V);
        lastShot = t;
        return true;
    }

    // A fixed change of velocity along the heading (7.1).
    function kick() as Void {
        push(false);
    }

    // UP's kick on its press, which the menu its long press opens takes back (6.5). Only this one
    // is remembered for that: a kick from another button or the autopilot meanwhile is not.
    function kickToUndo() as Void {
        push(true);
    }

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

    function undoKick() as Void {
        vx -= kickX;
        vy -= kickY;
    }

    function capShip() as Void {
        var k = Physics.capFactor(vx, vy, Physics.VMAX);
        vx *= k;
        vy *= k;
    }

    // Keeps a rock within its size's fastest speed this wave, and so within the budget that
    // stops fast pairs passing through each other (7.4).
    function capRock(i as Number) as Void {
        var k = Physics.capFactor(w.avx[i], w.avy[i], Rocks.SPEED_MAX[w.asize[i]] * speedMul);
        w.avx[i] *= k;
        w.avy[i] *= k;
    }

    // One step, of dt seconds, at most Physics.DT_CLAMP.
    function update(dt as Float) as Void {
        t += dt;
        motion.update(dt);
        var active = state == PLAY;
        // Taken whatever the state, so that one made while the ship explodes is not kept (12.2). The
        // sensor tells of a shake up to a second late, so one is ignored for that long afterwards too.
        _shakeT -= dt;
        if (cfg.shake && motion.takeShake() && active && _shakeT <= 0.0) {
            restartWave();
        }
        if (active) {
            steer(dt);
        }
        flameT -= dt;
        invT -= dt;
        waveMsgT -= dt;
        w.moveRocks(dt);
        w.moveBullets(dt);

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
    }

    // The ship's part of a step, in 7.3's order.
    private function steer(dt as Float) as Void {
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
        if (heldFire || fireOn) {
            fire(AUTOFIRE);
        }
        pilot.step(self, dt, turn);

        thrust = 0.0;
        if (cfg.tilt) {
            // Roll sets a rate, so the heading stays on its steps.
            _tiltAcc += motion.turnRate(headings.count) * dt;
            while (_tiltAcc >= 1.0) {
                rotate(1);
                _tiltAcc -= 1.0;
            }
            while (_tiltAcc <= -1.0) {
                rotate(-1);
                _tiltAcc += 1.0;
            }
            thrust = motion.drive(self, dt);
            capShip();
        }
        if (cfg.canMove()) {
            var f = Physics.dragFactor(dt, cfg.tau);
            vx *= f;
            vy *= f;
            kickX *= f;
            kickY *= f;
            if (cfg.tau > 0.0 && vx * vx + vy * vy < Physics.STOPPED) {
                vx = 0.0;
                vy = 0.0;
            }
            sx += vx * dt;
            sy += vy * dt;
            var k = Physics.wrapFactor(sx * sx + sy * sy, Physics.SHIP_R);
            sx *= k;
            sy *= k;
        }
    }

    private function hitRocks(count as Number) as Void {
        for (var b = 0; b < w.bullets; b++) {
            if (w.blife[b] <= 0.0) {
                continue;
            }
            for (var i = 0; i < count; i++) {
                if (w.adead[i] || !w.bulletHits(b, w.ax[i], w.ay[i], Rocks.RADIUS[w.asize[i]] + Physics.BULLET_R)) {
                    continue;
                }
                w.blife[b] = 0.0;
                if (playing()) {
                    score += Rocks.POINTS[w.asize[i]];
                }
                split(i);
                break;
            }
        }
    }

    private function hitShip(count as Number) as Void {
        for (var i = 0; i < count; i++) {
            if (w.adead[i]) {
                continue;
            }
            var dx = w.ax[i] - sx;
            var dy = w.ay[i] - sy;
            var rr = Physics.SHIP_R + Rocks.RADIUS[w.asize[i]] * Rocks.HULL;
            if (dx * dx + dy * dy < rr * rr) {
                split(i);
                killShip();
                return;
            }
        }
    }

    // Destroys rock i. A large or medium one leaves two of the next size, each off to one side
    // of the way it was going (8.2).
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

    function killShip() as Void {
        w.burst(fx, sx, sy, 18, 0.45, 1.0);
        lives--;
        state = DYING;
        deadT = DYING_TIME;
        clearHeld();
        Feedback.hit();
    }

    // The end of a step: the explosion's end, and the next wave.
    private function advance(dt as Float) as Void {
        if (state == DYING) {
            deadT -= dt;
            if (deadT <= 0.0) {
                if (lives > 0) {
                    resetShip();
                    invT = RESPAWN_INVULNERABLE;
                    _shakeT = LATE_SHAKE;
                    state = PLAY;
                } else {
                    // Counted while it is still the game in progress.
                    keepBest();
                    state = OVER;
                }
            }
        }
        if (state == PLAY && cfg.rocks) {
            if (w.rocks > 0) {
                waveT = WAVE_DELAY;
                return;
            }
            waveT -= dt;
            if (waveT <= 0.0) {
                pace.end();
                startWave();
                waveT = WAVE_DELAY;
            }
        }
    }

    private function startWave() as Void {
        wave++;
        waveScore = score;
        speedMul = Rocks.speedMul(wave, cfg.ramped);
        var count = Rocks.waveSize(wave, pace.cap);
        pace.start(count);
        for (var i = 0; i < count; i++) {
            spawnFromRim();
        }
        waveMsgT = WAVE_MESSAGE;
    }

    // A large rock just outside the screen, moving toward a point near the centre.
    private function spawnFromRim() as Void {
        var a = rng.between(0.0, Sines.TWO_PI);
        var d = 1.0 + Rocks.RADIUS[0] * 0.95;
        var x = Math.sin(a).toFloat() * d;
        var y = -Math.cos(a).toFloat() * d;
        var ta = rng.between(0.0, Sines.TWO_PI);
        var tr = rng.between(0.1, 0.6);
        var dx = Math.sin(ta).toFloat() * tr - x;
        var dy = -Math.cos(ta).toFloat() * tr - y;
        var v = rng.between(Rocks.SPEED_MIN[0], Rocks.SPEED_MAX[0]) * speedMul / Math.sqrt(dx * dx + dy * dy).toFloat();
        w.addRock(rng, 0, x, y, dx * v, dy * v, 0.0);
    }

    private function resetShip() as Void {
        sx = 0.0;
        sy = 0.0;
        vx = 0.0;
        vy = 0.0;
        flameT = 0.0;
        thrust = 0.0;
        _tiltAcc = 0.0;
        shield.reset();
    }

}
