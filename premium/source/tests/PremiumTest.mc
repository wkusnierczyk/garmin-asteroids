import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;
import Toybox.WatchUi;


// A wrist that shakes when told to.
(:test)
class ToldShaken extends NoMotion {

    var told as Boolean = false;

    function initialize() {
        NoMotion.initialize();
    }

    function takeShake() as Boolean {
        var was = told;
        told = false;
        return was;
    }

}


// The Premium subsystems. A game here is given them by hand, so the development build runs these
// whichever edition its switch is at.
(:test)
class PremiumTest {

    static function config() as Config {
        var cfg = new Config();
        cfg.shield = 2;
        return cfg;
    }

    static function game(cfg as Config) as Game {
        var g = Check.emptyGame(cfg);
        g.shield = new Shield();
        g.pilot = new Autopilot();
        g.rockPhysics = new RockPhysics();
        g.selfHit = new SelfHit();
        g.motion = new Motion();
        return g;
    }

    // Up before a contact, at the longest frame, whatever the approach; then down, then ready.
    (:test)
    static function theShieldIsUpInTime(logger as Test.Logger) as Boolean {
        for (var i = 0; i < 20; i++) {
            var g = game(config());
            Check.rock(g, 2, 0.0, -0.5 - i * 0.01, 0.0, 0.52);
            Check.run(g, 10, 0.1);
            Check.equal(g.lives, 3, "lives, approach " + i);
            Test.assert(g.shield.isActive());
            // It ends within its 2 s, and then takes 4.
            g.w.clear();
            Check.run(g, 20, 0.1);
            Check.equal(g.shield.phase, NoShield.RECHARGING, "recharging");
            Check.run(g, 41, 0.1);
            Check.equal(g.shield.phase, NoShield.READY, "ready");
        }
        return true;
    }

    (:test)
    static function aRockThatPassesWideDoesNotRaiseIt(logger as Test.Logger) as Boolean {
        var g = game(config());
        Check.rock(g, 2, 0.2, -0.9, 0.0, 0.38);
        Check.run(g, 40, 0.1);
        Check.equal(g.shield.phase, NoShield.READY, "phase");
        return true;
    }

    (:test)
    static function contactWhileRechargingKills(logger as Test.Logger) as Boolean {
        var g = game(config());
        g.shield.phase = NoShield.RECHARGING;
        g.shield.left = 4.0;
        Check.rock(g, 2, 0.0, -0.3, 0.0, 0.38);
        Check.run(g, 10, 0.1);
        Check.equal(g.state, Game.DYING, "state");
        return true;
    }

    // Head on at closing speed u, by mass (10.4): a small rock leaves 1.6 u faster and the ship
    // takes 0.4 u; with a medium one both change by u; off a large one the ship takes 2 u.
    (:test)
    static function shieldBouncesByMass(logger as Test.Logger) as Boolean {
        var u = 0.1;
        var rock = [0.0, 1.0, 1.6] as Array<Float>;
        var ship = [2.0, 1.0, 0.4] as Array<Float>;
        for (var size = 0; size < 3; size++) {
            var g = game(config());
            var i = Check.rock(g, size, 0.0, -0.09, 0.0, u);
            g.shield.phase = NoShield.ACTIVE;
            g.shield.collide(g, 1);
            Check.near(g.w.avy[i], u - rock[size] * u, Check.CLOSE, "rock of size " + size);
            Check.near(g.vy, ship[size] * u, Check.CLOSE, "ship, size " + size);
            // Apart afterwards.
            Test.assert(g.sy - g.w.ay[i] >= Physics.SHIELD_R + Rocks.RADIUS[size] * 0.9 - Check.CLOSE);
        }
        var cfg = config();
        cfg.bounceByMass = false;
        var g = game(cfg);
        var i = Check.rock(g, 0, 0.0, -0.09, 0.0, u);
        g.shield.collide(g, 1);
        Check.near(g.w.avy[i], -u, Check.CLOSE, "rigid: the rock turns back");
        Check.near(g.vy, 0.0, 0.0, "rigid: the ship stays");
        return true;
    }

    // Two rocks head on: momentum holds, with masses as r squared, and so does energy.
    (:test)
    static function rocksBounceOffEachOther(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.rockHits = Config.BOUNCE;
        var g = game(cfg);
        // Room under every cap.
        g.speedMul = 10.0;
        var a = Check.rock(g, 0, -0.1, 0.0, 0.1, 0.02);
        var b = Check.rock(g, 2, 0.1, 0.03, -0.3, 0.0);
        var ma = Rocks.RADIUS[0] * Rocks.RADIUS[0];
        var mb = Rocks.RADIUS[2] * Rocks.RADIUS[2];
        g.rockPhysics.collide(g, 2);
        var w = g.w;
        Check.near(ma * w.avx[a] + mb * w.avx[b], ma * 0.1 - mb * 0.3, 0.000001, "momentum x");
        Check.near(ma * w.avy[a] + mb * w.avy[b], ma * 0.02, 0.000001, "momentum y");
        Check.near(ma * (w.avx[a] * w.avx[a] + w.avy[a] * w.avy[a]) + mb * (w.avx[b] * w.avx[b] + w.avy[b] * w.avy[b]),
            ma * 0.0104 + mb * 0.09, 0.000001, "energy");
        var dx = w.ax[b] - w.ax[a];
        var dy = w.ay[b] - w.ay[a];
        Check.near(Math.sqrt(dx * dx + dy * dy).toFloat(), 0.225, Check.CLOSE, "apart");
        return true;
    }

    (:test)
    static function rocksSplitOnlyWhenSetTo(logger as Test.Logger) as Boolean {
        var want = [2, 2, 3];
        for (var mode = 0; mode < 3; mode++) {
            var cfg = config();
            cfg.rockHits = mode;
            var g = game(cfg);
            Check.rock(g, 1, -0.5, 0.5, 0.2, 0.0);
            Check.rock(g, 2, -0.38, 0.5, -0.3, 0.0);
            Check.run(g, 4, 0.05);
            // Split: the medium one into two, and the small one only bounced.
            Check.equal(g.w.rocks, want[mode], "mode " + mode);
            Check.equal(g.score, 0, "no points");
        }
        return true;
    }

    // New fragments overlap, and leave every rock alone for 0.4 s, even one they are closing on.
    (:test)
    static function fragmentsDoNotCascade(logger as Test.Logger) as Boolean {
        for (var fresh = 0; fresh < 2; fresh++) {
            var cfg = config();
            cfg.rockHits = Config.SPLIT;
            var g = game(cfg);
            var i = Check.rock(g, 1, 0.5, 0.5, 0.02, 0.0);
            Check.rock(g, 1, 0.6, 0.5, -0.02, 0.0);
            g.w.aghost[i] = fresh == 1 ? Rocks.GHOST : 0.0;
            Check.run(g, 5, 0.05);
            Check.equal(g.w.rocks, fresh == 1 ? 2 : 4, fresh == 1 ? "fresh" : "past it");
        }
        return true;
    }

    // 2 R out and back through the far rim: a shot from the centre returns to it (5.2).
    (:test)
    static function aShotAcrossTheScreenComesBack(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.shield = 0;
        cfg.range = 2.0;
        cfg.selfShoot = true;
        var g = game(cfg);
        g.fire(0.0);
        Check.run(g, 10, 0.05);
        Check.equal(g.state, Game.PLAY, "on its way");
        Check.run(g, 25, 0.05);
        Check.equal(g.state, Game.DYING, "hit");
        // A shield takes it.
        cfg.shield = Config.PERMANENT;
        g = game(cfg);
        g.fire(0.0);
        Check.run(g, 35, 0.05);
        Check.equal(g.state, Game.PLAY, "absorbed");
        Check.equal(g.w.bullets, 0, "bullets");
        return true;
    }

    (:test)
    static function theAutopilotAimsAndShoots(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.autoRotate = true;
        cfg.autoShoot = true;
        var g = game(cfg);
        Check.rock(g, 2, 0.7, 0.0, -0.3, 0.0);
        Check.run(g, 35, 0.05);
        Check.equal(g.score, 100, "score");
        Check.equal(g.lives, 3, "lives");
        return true;
    }

    // All three assists step aside while a rotate button is held (13).
    (:test)
    static function theAutopilotYieldsToThePlayer(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.autoRotate = true;
        cfg.autoShoot = true;
        cfg.autoThrust = true;
        var g = game(cfg);
        Check.rock(g, 0, 0.0, -0.6, 0.0, 0.1);
        g.pilot.step(g, 0.05, 1);
        Check.equal(g.w.bullets, 0, "steering");
        g.pilot.step(g, 0.05, 0);
        Check.equal(g.w.bullets, 1, "not steering");
        return true;
    }

    // It kicks only when that widens the gap: away from a rock behind, not into one ahead.
    (:test)
    static function theAutopilotKicksOnlyToEscape(logger as Test.Logger) as Boolean {
        for (var side = -1; side <= 1; side += 2) {
            var cfg = config();
            cfg.shield = 0;
            cfg.autoThrust = true;
            var g = game(cfg);
            Check.rock(g, 2, 0.0, 0.3 * side, 0.0, -0.3 * side);
            g.pilot.step(g, 0.05, 0);
            Check.near(g.vy, side > 0 ? -0.18 : 0.0, Check.CLOSE, "rock at " + side);
            // Its flame has a colour of its own, until the player kicks.
            Test.assertEqual(g.autoKick, side > 0);
            g.kick();
            Test.assert(!g.autoKick);
        }
        return true;
    }

    (:test)
    static function tiltHasADeadZoneAndAFullAngle(logger as Test.Logger) as Boolean {
        Check.near(Motion.band(4.0, 4.0, 22.0), 0.0, 0.0, "the edge");
        Check.near(Motion.band(-13.0, 4.0, 22.0), -0.5, Check.CLOSE, "half way");
        Check.near(Motion.band(60.0, 4.0, 22.0), 1.0, 0.0, "past full");
        Check.near(Motion.halfTurn(350.0), -10.0, Check.CLOSE, "the short way round");
        return true;
    }

    // Full roll turns the ship once in 1.6 s; pitch drives it, and braking stops it dead.
    (:test)
    static function tiltSteersAndBrakes(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.tilt = true;
        cfg.tau = 0.0;
        var g = game(cfg);
        var motion = g.motion as Motion;
        motion.rollTo = 22.0;
        motion.roll = 22.0;
        Check.run(g, 16, 0.05);
        Check.equal(g.h, 16, "half a turn in 0.8 s");
        motion.rollTo = 0.0;
        motion.roll = 0.0;
        motion.pitchTo = 30.0;
        motion.pitch = 30.0;
        Check.run(g, 10, 0.05);
        Check.near(g.vy, 0.275, 0.001, "half a second of thrust");
        motion.pitchTo = -30.0;
        motion.pitch = -30.0;
        Check.run(g, 8, 0.05);
        Check.near(g.vy, 0.0, 0.0, "stopped");
        return true;
    }

    // Nose up set to fire: no brake (no drag here, so the speed holds), and shots as from a held
    // fire button, the first at once and then one each 0.22 s (11.1).
    (:test)
    static function noseUpFiresWhenSetTo(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.tilt = true;
        cfg.tau = 0.0;
        cfg.noseFire = true;
        var g = game(cfg);
        var motion = g.motion as Motion;
        g.vy = 0.3;
        motion.pitchTo = -30.0;
        motion.pitch = -30.0;
        Check.run(g, 1, 0.05);
        Check.equal(g.w.bullets, 1, "the first shot at once");
        Check.near(g.vy, 0.3, Check.CLOSE, "no brake");
        // At 0.05 s a frame, the next shot is due 0.25 s on: five frames.
        Check.run(g, 4, 0.05);
        Check.equal(g.w.bullets, 1, "not before the autofire rate");
        Check.run(g, 1, 0.05);
        Check.equal(g.w.bullets, 2, "then at it");
        // Level again: no more.
        motion.pitchTo = 0.0;
        motion.pitch = 0.0;
        Check.run(g, 10, 0.05);
        Check.equal(g.w.bullets, 2, "none level");
        // With brake, the default, nose up fires nothing and stops the ship.
        cfg.noseFire = false;
        g.w.clear();
        motion.pitchTo = -30.0;
        motion.pitch = -30.0;
        Check.run(g, 8, 0.05);
        Check.equal(g.w.bullets, 0, "brake: no shot");
        Check.near(g.vy, 0.0, 0.0, "brake: stopped");
        return true;
    }

    // Tilt and tap mode's level button, START by default, takes the attitude the watch is in as the
    // neutral one (6.2, 11.1), and turns nothing itself.
    (:test)
    static function aLevelButtonLevelsTilt(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.tilt = true;
        var g = Check.emptyGame(cfg);
        var motion = new Motion();
        g.motion = motion;
        var input = new Input(g);
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.LEVEL, "START levels");
        motion.sample(0.0, 0.0, 1.0);
        motion.sample(0.17365, 0.0, 0.98481);
        var off = (motion.rollTo.abs() + motion.pitchTo.abs()).toFloat();
        Check.near(off, 10.0, 0.05, "tilted from the start's attitude");
        var h = g.h;
        Test.assertMessage(input.pressed(WatchUi.KEY_ENTER, 1000), "the game's");
        input.released(WatchUi.KEY_ENTER, 1100);
        Check.equal(g.h, h, "no turn");
        motion.sample(0.17365, 0.0, 0.98481);
        Check.near(motion.rollTo, 0.0, 0.0, "level here: roll");
        Check.near(motion.pitchTo, 0.0, 0.0, "level here: pitch");
        motion.sample(0.0, 0.0, 1.0);
        off = (motion.rollTo.abs() + motion.pitchTo.abs()).toFloat();
        Check.near(off, 10.0, 0.05, "flat is now tilted");
        return true;
    }

    // The neutral attitude is the first one read, and a jolt does not steer.
    (:test)
    static function tiltIsRelativeAndIgnoresJolts(logger as Test.Logger) as Boolean {
        var motion = new Motion();
        motion.sample(0.5, 0.0, 0.866);
        Check.near(motion.rollTo, 0.0, 0.0, "neutral");
        motion.sample(0.6428, 0.0, 0.766);
        Check.near(motion.rollTo, 10.0, 0.05, "ten degrees on");
        motion.sample(2.0, 0.0, 1.0);
        Check.near(motion.rollTo, 10.0, 0.05, "a jolt");
        return true;
    }

    // Tilting right (x) turns and tipping 12 o'clock away (y) thrusts, never the other way round,
    // whichever way z points (11.2; the owner's epix Pro turned on pitch and thrust on roll).
    (:test)
    static function tiltReadsTheWatchsAxes(logger as Test.Logger) as Boolean {
        var s = 0.17365;
        var c = 0.98481;
        var up = [1.0, -1.0] as Array<Float>;
        for (var i = 0; i < up.size(); i++) {
            var z = up[i];
            var motion = new Motion();
            motion.sample(0.0, 0.0, z);
            motion.sample(s, 0.0, c * z);
            Check.near(motion.rollTo, 10.0, 0.05, "right turns");
            Check.near(motion.pitchTo, 0.0, 0.05, "right does not thrust");
            motion.sample(0.0, s, c * z);
            Check.near(motion.rollTo, 0.0, 0.05, "away does not turn");
            Check.near(motion.pitchTo, 10.0, 0.05, "away thrusts");
            motion.sample(-s, -s, c * z);
            Test.assertMessage(motion.rollTo < -9.0 && motion.pitchTo < -9.0, "left and toward");
        }
        return true;
    }

    // A 5 Hz shake is one; a single 2.4 g flick is not (18.1), nor is a second one within 2 s.
    (:test)
    static function shakesAndFlicks(logger as Test.Logger) as Boolean {
        var flick = [0.2, 0.9, 2.4, 1.1, -0.6, -0.3, 0.1, 0.0, 0.0, 0.0] as Array<Float>;
        var detector = new ShakeDetector();
        for (var i = 0; i < flick.size(); i++) {
            Test.assert(!detector.feed(flick[i]));
        }
        for (var amp = 2.2; amp < 3.0; amp += 0.2) {
            detector = new ShakeDetector();
            Check.equal(shakes(detector, amp, 15), 1, "one burst of shaking");
            Check.equal(shakes(detector, amp, 15), 0, "another at once");
            // Two seconds of rest.
            for (var i = 0; i < 50; i++) {
                detector.feed(0.0);
            }
            Check.equal(shakes(detector, amp, 15), 1, "and later");
        }
        // Three slow swings, 0.6 s apart, are only play.
        detector = new ShakeDetector();
        for (var i = 0; i < 60; i++) {
            Test.assert(!detector.feed(i % 15 == 0 ? (i % 30 == 0 ? 2.0 : -2.0) : 0.0));
        }
        return true;
    }

    // The way the watch feeds it: raw thousandths of g, a second at a time, gravity included. A
    // shake askew runs along both axes, whose detectors finish apart, and is still one shake.
    (:test)
    static function oneShakeAcrossBatchesCountsOnce(logger as Test.Logger) as Boolean {
        for (var start = 0; start < 25; start++) {
            var motion = new Motion();
            var count = 0;
            for (var batch = 0; batch < 4; batch++) {
                var x = new [25] as Array<Number>;
                var y = new [25] as Array<Number>;
                for (var i = 0; i < 25; i++) {
                    // 0.9 s of it, from the second batch on.
                    var k = batch * 25 + i - 25 - start;
                    var s = k >= 0 && k < 23 ? Math.sin(2 * Math.PI * 5 * k / 25.0 + 0.3).toFloat() : 0.0;
                    var lag = k >= 5 && k < 23 ? Math.sin(2 * Math.PI * 5 * k / 25.0 + 1.2).toFloat() : 0.0;
                    x[i] = (2600 * s).toNumber() + 300;
                    y[i] = (2400 * lag).toNumber() - 200;
                }
                motion.findShake(x, y);
                if (motion.takeShake()) {
                    count++;
                }
            }
            Check.equal(count, 1, "from sample " + start);
        }
        // Held still, with all of gravity along one axis, it is none.
        var still = new Motion();
        for (var batch = 0; batch < 3; batch++) {
            still.findShake(World.numbers(25), [1000, 1010, 990, 1000, 1000] as Array<Number>);
        }
        Test.assert(!still.takeShake());
        return true;
    }

    // A shake found while only tilt runs the listener is dropped, and does not restart a wave once
    // shake is turned on.
    (:test)
    static function aShakeBeforeTheSettingIsDropped(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.tilt = true;
        var motion = new Motion();
        motion.run(true, cfg);
        var x = new [25] as Array<Number>;
        for (var i = 0; i < 25; i++) {
            x[i] = (2600 * Math.sin(2 * Math.PI * 5 * i / 25.0 + 0.3)).toNumber() + 300;
        }
        motion.findShake(x, World.numbers(25));
        cfg.shake = true;
        motion.run(true, cfg);
        Test.assert(!motion.takeShake());
        motion.run(false, cfg);
        // The same samples with shake on from the start are a shake: the control.
        var control = new Motion();
        control.run(true, cfg);
        control.findShake(x, World.numbers(25));
        Test.assert(control.takeShake());
        control.run(false, cfg);
        return true;
    }

    // A rock shot in this frame is no threat: it does not raise the shield.
    (:test)
    static function aShotRockRaisesNoShield(logger as Test.Logger) as Boolean {
        var g = game(config());
        var i = Check.rock(g, 2, 0.0, -0.15, 0.0, 0.52);
        g.w.adead[i] = true;
        g.shield.update(g, 0.05, g.w.rocks);
        Check.equal(g.shield.phase, NoShield.READY, "a dead rock");
        g.w.adead[i] = false;
        g.shield.update(g, 0.05, g.w.rocks);
        Test.assert(g.shield.isActive());
        return true;
    }

    // A shake is told up to a second late, so one made during the explosion arrives after it.
    (:test)
    static function aShakeDuringTheExplosionIsIgnored(logger as Test.Logger) as Boolean {
        var cfg = config();
        cfg.shake = true;
        var g = game(cfg);
        var motion = new ToldShaken();
        g.motion = motion;
        g.lives = 3;
        g.killShip();
        Check.run(g, 17, 0.1);
        Check.equal(g.state, Game.PLAY, "back");
        Check.rock(g, 0, 0.5, 0.5, 0.0, 0.0);
        motion.told = true;
        Check.run(g, 1, 0.1);
        Check.equal(g.w.rocks, 1, "too early to be a new one");
        Check.run(g, 10, 0.1);
        motion.told = true;
        Check.run(g, 1, 0.1);
        Check.equal(g.w.rocks, 0, "a new one clears the field");
        return true;
    }

    private static function shakes(detector as ShakeDetector, amp as Float, samples as Number) as Number {
        var count = 0;
        for (var i = 0; i < samples; i++) {
            if (detector.feed(amp * Math.sin(2 * Math.PI * 5 * i / 25.0 + 0.3).toFloat())) {
                count++;
            }
        }
        return count;
    }

    // Changing a setting in play (16.2).
    (:test)
    static function settingsApplyAtOnce(logger as Test.Logger) as Boolean {
        var g = game(config());
        g.h = 8;
        g.vx = 0.3;
        g.sx = 0.5;
        g.shield.phase = NoShield.RECHARGING;
        Check.rock(g, 0, 0.5, 0.5, 0.0, 0.0);
        var next = config();
        next.headings = 64;
        next.shield = 1;
        next.thrust = false;
        next.rocks = false;
        g.configure(next);
        Check.equal(g.h, 16, "the heading remapped");
        Check.equal(g.shield.phase, NoShield.READY, "the shield ready");
        Check.near(g.sx, 0.0, 0.0, "a fixed ship is in the middle");
        Check.near(g.vx, 0.0, 0.0, "and still");
        Check.equal(g.w.rocks, 0, "no rocks");
        Check.run(g, 30, 0.1);
        Check.equal(g.w.rocks, 0, "nor waves");
        g.configure(config());
        Check.run(g, 6, 0.1);
        Test.assert(g.w.rocks > 0);
        return true;
    }

}
