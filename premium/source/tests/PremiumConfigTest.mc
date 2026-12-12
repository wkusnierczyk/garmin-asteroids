import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.Test;


// Every value of every setting, and what the game plays by for it (design/DESIGN.md, 16.1).
(:test)
class PremiumConfigTest {

    // The config with one setting at one value, the stored setting left as it was.
    private static function with(key as String, value as Number) as PremiumConfig {
        var was = PropertyUtils.getChoice(key, SettingRows.defaultOf(key), 99);
        Properties.setValue(key, value);
        var cfg = new PremiumConfig();
        Properties.setValue(key, was);
        return cfg;
    }

    (:test)
    static function switchesReachTheirFields(logger as Test.Logger) as Boolean {
        for (var v = 0; v < 2; v++) {
            var on = v == 1;
            Test.assertEqual(with("layout", v).layout, on ? Config.LAYOUT_B : Config.LAYOUT_A);
            Test.assertEqual(with("steer", v).tilt, on);
            Test.assertEqual(with("thrust", v).thrust, on);
            Test.assertEqual(with("kickTiming", v).kickOnPress, on);
            Test.assertEqual(with("shake", v).shake, on);
            Test.assertEqual(with("selfShoot", v).selfShoot, on);
            Test.assertEqual(with("autoShoot", v).autoShoot, on);
            Test.assertEqual(with("autoRotate", v).autoRotate, on);
            Test.assertEqual(with("autoThrust", v).autoThrust, on);
            Test.assertEqual(with("bounce", v).bounceByMass, on);
            Test.assertEqual(with("asteroids", v).rocks, !on);
            Test.assertEqual(with("difficulty", v).ramped, on);
        }
        return true;
    }

    (:test)
    static function listsReachTheirFields(logger as Test.Logger) as Boolean {
        var headings = [16, 32, 64];
        var recharges = [2, 4, 8];
        var drags = [0.0, 4.0, 1.5];
        var hits = [Config.PASS, Config.BOUNCE, Config.SPLIT];
        var layouts = [Config.LAYOUT_A, Config.LAYOUT_B, Config.LAYOUT_C];
        for (var v = 0; v < 3; v++) {
            Test.assertEqual(with("layout", v).layout, layouts[v]);
            Test.assertEqual(with("headings", v).headings, headings[v]);
            Test.assertEqual(with("recharge", v).recharge, recharges[v]);
            Test.assertEqual(with("drag", v).tau, drags[v]);
            Test.assertEqual(with("astHits", v).rockHits, hits[v]);
        }
        var ranges = [0.5, 1.0, 1.5, 2.0];
        var shields = [0, 1, 2, Config.PERMANENT];
        for (var v = 0; v < 4; v++) {
            Test.assertEqual(with("range", v).range, ranges[v]);
            Test.assertEqual(with("shield", v).shield, shields[v]);
        }
        return true;
    }

    // A layout's buttons come from its own keys, and a reset set on the phone puts them back and is
    // itself put back to keep (16.3).
    (:test)
    static function presetsAndTheirReset(logger as Test.Logger) as Boolean {
        var layout = PropertyUtils.getChoice("layout", 0, 3);
        try {
            Properties.setValue("layout", Config.LAYOUT_B);
            Properties.setValue("bUp", Input.FIRE);
            var cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.FIRE, "B's UP as set");
            Check.equal(cfg.buttons[1], Input.RIGHT, "B's START as by default");
            Properties.setValue("bReset", 1);
            cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.KICK, "B's UP reset");
            Check.equal(Properties.getValue("bReset") as Number, 0, "the reset back to keep");
        } finally {
            // As it was, whatever failed.
            Layouts.reset(Config.LAYOUT_B);
            Properties.setValue("layout", layout);
        }
        return true;
    }

}
