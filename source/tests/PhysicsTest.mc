import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;


(:test)
class PhysicsTest {

    // Past the limit an object comes back on the other side, just inside, and stays there.
    (:test)
    static function wrapCrossesOnceAndDoesNotFlipBack(logger as Test.Logger) as Boolean {
        Check.near(Physics.wrapFactor(0.99, 0.0), 1.0, 0.0, "inside");
        Check.near(Physics.wrapFactor(1.05 * 1.05, 0.06), 1.0, 0.0, "past the rim, within the margin");
        var x = 1.07;
        var k = Physics.wrapFactor(x * x, 0.06);
        x *= k;
        Check.near(x, -0.995 * 1.06, Check.CLOSE, "the far side");
        Check.near(Physics.wrapFactor(x * x, 0.06), 1.0, 0.0, "the next frame");
        return true;
    }

    (:test)
    static function segHitFindsWhatAPointTestMisses(logger as Test.Logger) as Boolean {
        Test.assert(Physics.segHit(-1.0, 0.0, 1.0, 0.0, 0.0, 0.05, 0.06));
        Test.assert(!Physics.segHit(-1.0, 0.0, 1.0, 0.0, 0.0, 0.07, 0.06));
        // Beyond either end, it is the end that counts.
        Test.assert(Physics.segHit(0.0, 0.0, 1.0, 0.0, 1.05, 0.0, 0.06));
        Test.assert(!Physics.segHit(0.0, 0.0, 1.0, 0.0, 1.07, 0.0, 0.06));
        Test.assert(!Physics.segHit(0.0, 0.0, 1.0, 0.0, -0.07, 0.0, 0.06));
        // A bullet that has not moved.
        Test.assert(Physics.segHit(0.3, 0.3, 0.3, 0.3, 0.3, 0.35, 0.06));
        return true;
    }

    // One step of 0.1 s drags as much as two of 0.05 s, or a jittery timer would change the glide.
    (:test)
    static function dragDoesNotDependOnTheFrameRate(logger as Test.Logger) as Boolean {
        var whole = Physics.dragFactor(0.1, 1.5);
        var half = Physics.dragFactor(0.05, 1.5);
        Check.near(whole, half * half, Check.CLOSE, "drag");
        Check.near(Physics.dragFactor(1.5, 1.5), 0.367879, Check.CLOSE, "one time constant");
        Check.near(Physics.dragFactor(0.1, 0.0), 1.0, 0.0, "Newtonian");
        return true;
    }

    (:test)
    static function capShortensAndKeepsTheDirection(logger as Test.Logger) as Boolean {
        Check.near(Physics.capFactor(0.3, 0.4, 0.6), 1.0, 0.0, "within");
        Check.near(Physics.capFactor(0.6, 0.8, 0.6), 0.6, Check.CLOSE, "past");
        Check.near(Physics.capFactor(0.0, 0.0, 0.6), 1.0, 0.0, "at rest");
        return true;
    }

    // The fastest pair closes less in the longest frame than their circles are wide (7.4).
    (:test)
    static function noPairCanPassThroughInOneFrame(logger as Test.Logger) as Boolean {
        for (var wave = 1; wave < 30; wave++) {
            var closing = (Physics.VMAX + Rocks.SPEED_MAX[2] * Rocks.speedMul(wave, true)) * Physics.DT_CLAMP;
            Test.assert(closing < Physics.SHIP_R + Rocks.RADIUS[2]);
        }
        return true;
    }

    (:test)
    static function wavesGrowToTheirCaps(logger as Test.Logger) as Boolean {
        var sizes = [1, 2, 3, 4, 5, 6, 7, 8, 8, 8];
        for (var i = 0; i < sizes.size(); i++) {
            Check.equal(Rocks.waveSize(i + 1, Rocks.WAVE_MAX), sizes[i], "wave " + (i + 1));
        }
        Check.equal(Rocks.waveSize(3, 5), 3, "under the watch's cap");
        Check.equal(Rocks.waveSize(9, 5), 5, "at the watch's cap");
        Check.near(Rocks.speedMul(1, true), 1.0, Check.CLOSE, "wave 1");
        Check.near(Rocks.speedMul(4, true), 1.3, Check.CLOSE, "wave 4");
        Check.near(Rocks.speedMul(5, true), 1.368421, Check.CLOSE, "wave 5, the cap");
        Check.near(Rocks.speedMul(9, false), 1.0, 0.0, "no ramp");
        Check.near(Rocks.SPEED_CAP, ((Physics.SHIP_R + 0.055) / Physics.DT_CLAMP - Physics.VMAX - 0.03) / 0.38,
            Check.CLOSE, "the cap's derivation");
        return true;
    }

    (:test)
    static function headingsPointClockwiseFromUp(logger as Test.Logger) as Boolean {
        var counts = [16, 32, 64];
        for (var i = 0; i < 3; i++) {
            var h = new Headings(counts[i]);
            Check.near(h.dx[0], 0.0, Check.CLOSE, "up x");
            Check.near(h.dy[0], -1.0, Check.CLOSE, "up y");
            Check.near(h.dx[counts[i] / 4], 1.0, Check.CLOSE, "right x");
            Check.near(h.dy[counts[i] / 2], 1.0, Check.CLOSE, "down y");
            Check.equal(h.wrap(-1), counts[i] - 1, "before the first");
            Check.equal(h.wrap(counts[i]), 0, "after the last");
        }
        return true;
    }

    (:test)
    static function headingsRemap(logger as Test.Logger) as Boolean {
        Check.equal(new Headings(64).remap(8, 32), 16, "32 to 64");
        Check.equal(new Headings(16).remap(9, 32), 5, "32 to 16, halves up");
        Check.equal(new Headings(16).remap(31, 32), 0, "round to a whole turn");
        Check.equal(new Headings(32).remap(63, 64), 0, "64 to 32");
        return true;
    }

    (:test)
    static function rngRepeatsAndStaysInRange(logger as Test.Logger) as Boolean {
        var a = new Rng(42);
        var b = new Rng(42);
        for (var i = 0; i < 500; i++) {
            var x = a.unit();
            Test.assert(x >= 0.0 && x < 1.0);
            Test.assert(x == b.unit());
        }
        return true;
    }

    // The ship's shape fits its collision circle, and its nose is where bullets start (15.2).
    (:test)
    static function shipFitsItsHull(logger as Test.Logger) as Boolean {
        var p = ShipShape.HULL;
        Check.near(-p[1] * Physics.SHIP_R, Physics.NOSE, Check.CLOSE, "the nose");
        for (var i = 2; i < p.size(); i += 2) {
            Test.assert(p[i] * p[i] + p[i + 1] * p[i + 1] <= 1.0);
        }
        return true;
    }

}
