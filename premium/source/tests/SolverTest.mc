import Toybox.Lang;
import Toybox.Test;


(:test)
class SolverTest {

    (:test)
    static function contactTimes(logger as Test.Logger) as Boolean {
        Check.near(Solver.contactTime(1.0, 0.0, -0.5, 0.0, 0.2), 1.6, Check.CLOSE, "head on");
        Check.near(Solver.contactTime(0.1, 0.0, 5.0, 0.0, 0.2), 0.0, 0.0, "already touching");
        Check.near(Solver.contactTime(1.0, 0.0, 0.5, 0.0, 0.2), Solver.NEVER, 0.0, "moving apart");
        Check.near(Solver.contactTime(1.0, 0.0, -0.5, 0.4, 0.2), Solver.NEVER, 0.0, "passing wide");
        Check.near(Solver.contactTime(1.0, 0.0, 0.0, 0.0, 0.2), Solver.NEVER, 0.0, "both at rest");
        return true;
    }

    // Wherever it aims, a bullet fired there meets the target.
    (:test)
    static function interceptsMeet(logger as Test.Logger) as Boolean {
        for (var i = 0; i < 16; i++) {
            var px = 0.7 * Trig.SIN[i * 16];
            var py = 0.7 * Trig.SIN[(i * 16 + 64) & 255];
            var t = Solver.interceptTime(px, py, 0.3, -0.2, 1.3);
            Test.assert(t > 0.0);
            var x = px + 0.3 * t;
            var y = py - 0.2 * t;
            Check.near(x * x + y * y, 1.69 * t * t, 0.001, "target " + i);
        }
        // Running away faster than the bullet.
        Check.near(Solver.interceptTime(0.5, 0.0, 2.0, 0.0, 1.3), Solver.NEVER, 0.0, "out of reach");
        // As fast as the bullet, coming closer: the equation is linear.
        Check.near(Solver.interceptTime(0.5, 0.0, -1.3, 0.0, 1.3), 0.5 / 2.6, Check.CLOSE, "linear");
        return true;
    }

    (:test)
    static function stepsTowardADirection(logger as Test.Logger) as Boolean {
        Check.equal(Solver.stepToward(0.0, -1.0, 32), 0, "up");
        Check.equal(Solver.stepToward(1.0, 0.0, 32), 8, "right");
        Check.equal(Solver.stepToward(-1.0, 0.0, 32), 24, "left");
        Check.equal(Solver.stepToward(-0.01, -1.0, 32), 0, "just left of up");
        return true;
    }

    (:test)
    static function nearestApproach(logger as Test.Logger) as Boolean {
        Check.near(Solver.nearest2(1.0, 0.3, -1.0, 0.0, 5.0), 0.09, Check.CLOSE, "passing");
        Check.near(Solver.nearest2(1.0, 0.0, -1.0, 0.0, 0.5), 0.25, Check.CLOSE, "cut short");
        Check.near(Solver.nearest2(1.0, 0.0, 1.0, 0.0, 5.0), 1.0, Check.CLOSE, "leaving");
        return true;
    }

}
