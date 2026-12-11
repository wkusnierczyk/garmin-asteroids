import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;


(:test)
class DevTest {

    // The switch reaches every seam, both ways (design/DESIGN.md, 17.1).
    (:test)
    static function theSwitchChangesEdition(logger as Test.Logger) as Boolean {
        Test.assertEqual(Application.loadResource(Rez.Strings.AppName) as String, "Working Title Dev");
        var g = new Game(1);
        for (var i = 0; i < 2; i++) {
            Edition.toggle();
            g.rebuild();
            var premium = Edition.isPremium();
            Test.assertEqual(g.shield instanceof Shield, premium);
            Test.assertEqual(g.pilot instanceof Autopilot, premium);
            Test.assertEqual(g.rockPhysics instanceof RockPhysics, premium);
            Test.assertEqual(g.selfHit instanceof SelfHit, premium);
            Test.assertEqual(g.motion instanceof Motion, premium);
            Test.assertEqual(g.cfg instanceof PremiumConfig, premium);
        }
        return true;
    }

    (:test)
    static function frameTimesAsADistribution(logger as Test.Logger) as Boolean {
        var stats = new FrameStats("test");
        stats.clear();
        for (var i = 1; i <= 100; i++) {
            stats.add(i);
        }
        stats.add(4000);
        Check.equal(stats.total(), 101, "frames");
        Check.equal(stats.within(0.5), 51, "median");
        Check.equal(stats.within(0.95), 96, "95th");
        stats.save();
        Test.assertEqual(new FrameStats("test").text(), "51 / 96 / 4000");
        stats.clear();
        return true;
    }

    (:test)
    static function theWorstCaseRuns(logger as Test.Logger) as Boolean {
        var g = new Game(1);
        g.newGame();
        new Probe().worstCase(g);
        Check.equal(g.w.rocks, 32, "rocks");
        Check.run(g, 40, 0.05);
        return true;
    }

    // The Sensor page runs the accelerometer listener whatever tilt and shake are set to.
    (:test)
    static function theSensorPageListens(logger as Test.Logger) as Boolean {
        var motion = new LoggedMotion();
        LoggedMotion.logging = false;
        Test.assert(!motion.listens());
        LoggedMotion.logging = true;
        Test.assert(motion.listens());
        LoggedMotion.logging = false;
        return true;
    }

    // The load is held, frame after frame, whatever the shots destroy, and a restart ends it.
    (:test)
    static function theWorstCaseIsHeld(logger as Test.Logger) as Boolean {
        var g = new Game(1);
        g.newGame();
        var probe = new Probe();
        probe.worstCase(g);
        var shot = 0;
        for (var i = 0; i < 200; i++) {
            var before = g.score;
            g.update(0.05);
            if (g.score != before) {
                shot++;
            }
            probe.hold(g);
            Check.equal(g.w.rocks, 32, "rocks after frame " + i);
            Check.equal(g.w.bullets, World.BULLETS, "bullets after frame " + i);
        }
        Test.assertMessage(shot > 0, "the shots hit nothing, so nothing was put back");
        g.newGame();
        probe.hold(g);
        Check.equal(g.w.rocks, 0, "rocks after a restart");
        return true;
    }

}
