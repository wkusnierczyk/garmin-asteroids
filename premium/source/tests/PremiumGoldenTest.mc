import Toybox.Lang;
import Toybox.Test;


(:test)
class PremiumWrist extends Wrist {

    function initialize() {
        Wrist.initialize();
    }

    function hold(g as Game, roll as Float, pitch as Float) as Void {
        var motion = g.motion as Motion;
        motion.rollTo = roll;
        motion.pitchTo = pitch;
    }

}


(:test)
class PremiumGoldenTest {

    private static function play(n as Number) as Boolean {
        var g = PremiumTest.game(PremiumGolden.config(n));
        GoldenPlay.run("Premium " + n, g, PremiumGolden.seed(n), PremiumGolden.frames(n), PremiumGolden.script(n),
            PremiumGolden.counts(n), PremiumGolden.ship(n), PremiumGolden.rocks(n), new PremiumWrist());
        return true;
    }

    // One test each, so that each shows by itself.
    (:test)
    static function shieldByMassAndBounces(logger as Test.Logger) as Boolean {
        return play(0);
    }

    (:test)
    static function permanentShieldAndSplits(logger as Test.Logger) as Boolean {
        return play(1);
    }

    (:test)
    static function everyAssist(logger as Test.Logger) as Boolean {
        return play(2);
    }

    (:test)
    static function tiltAndOwnBullets(logger as Test.Logger) as Boolean {
        return play(3);
    }

    (:test)
    static function aWaveRestarted(logger as Test.Logger) as Boolean {
        return play(4);
    }

    (:test)
    static function autoThrust(logger as Test.Logger) as Boolean {
        return play(5);
    }

    (:test)
    static function noseUpFires(logger as Test.Logger) as Boolean {
        return play(6);
    }

}
