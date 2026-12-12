import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.Test;


// Every value of every setting, and what the game plays by for it (design/DESIGN.md, 16.1).
(:test)
class PremiumConfigTest {

    // The config with one setting at one value, the stored setting left as it was, and the level
    // button too, which the config may move (#37).
    private static function with(key as String, value as Number) as PremiumConfig {
        var was = PropertyUtils.getChoice(key, SettingRows.defaultOf(key), 99);
        var level = PropertyUtils.getChoice("tiltLevel", SettingRows.defaultOf("tiltLevel"), 99);
        Properties.setValue(key, value);
        var cfg = new PremiumConfig();
        Properties.setValue(key, was);
        Properties.setValue("tiltLevel", level);
        return cfg;
    }

    (:test)
    static function switchesReachTheirFields(logger as Test.Logger) as Boolean {
        for (var v = 0; v < 2; v++) {
            var on = v == 1;
            Test.assertEqual(with("layout", v).layout, on ? Config.LAYOUT_B : Config.LAYOUT_A);
            Test.assertEqual(with("steer", v).tilt, on);
            Test.assertEqual(with("noseUp", v).noseFire, on);
            Test.assertEqual(with("thrust", v).thrust, on);
            Test.assertEqual(with("kickTiming", v).kickOnPress, on);
            Test.assertEqual(with("shake", v).shake, on);
            Test.assertEqual(with("fireMode", v).continuousFire, on);
            Test.assertEqual(with("selfShoot", v).selfShoot, on);
            Test.assertEqual(with("bounce", v).bounceByMass, on);
            Test.assertEqual(with("asteroids", v).rocks, !on);
            Test.assertEqual(with("difficulty", v).ramped, on);
        }
        return true;
    }

    // The assists act only with Auto mode on; off, each keeps its own setting (13, #56).
    (:test)
    static function autoModeGatesTheAssists(logger as Test.Logger) as Boolean {
        var keys = ["autoMode", "autoShoot", "autoRotate", "autoThrust"] as Array<String>;
        var was = [] as Array<Number>;
        for (var k = 0; k < keys.size(); k++) {
            was.add(PropertyUtils.getChoice(keys[k], SettingRows.defaultOf(keys[k]), 2));
        }
        try {
            for (var mode = 0; mode < 2; mode++) {
                Properties.setValue("autoMode", mode);
                for (var v = 0; v < 2; v++) {
                    var on = mode == 1 && v == 1;
                    Properties.setValue("autoShoot", v);
                    Properties.setValue("autoRotate", v);
                    Properties.setValue("autoThrust", v);
                    var cfg = new PremiumConfig();
                    Test.assertEqual(cfg.autoShoot, on);
                    Test.assertEqual(cfg.autoRotate, on);
                    Test.assertEqual(cfg.autoThrust, on);
                }
                // One assist at a time reaches its own field alone.
                Properties.setValue("autoShoot", 1);
                Properties.setValue("autoRotate", 0);
                Properties.setValue("autoThrust", 0);
                var one = new PremiumConfig();
                Test.assertEqual(one.autoShoot, mode == 1);
                Test.assert(!one.autoRotate && !one.autoThrust);
            }
            // Off by default: a watch with nothing stored plays with no assist.
            Check.equal(SettingRows.defaultOf("autoMode"), 0, "Auto mode's default");
        } finally {
            for (var k = 0; k < keys.size(); k++) {
                Properties.setValue(keys[k], was[k]);
            }
        }
        return true;
    }

    (:test)
    static function listsReachTheirFields(logger as Test.Logger) as Boolean {
        var headings = [16, 32, 64];
        var recharges = [2, 4, 8];
        var drags = [0.0, 4.0, 1.5];
        var hits = [Config.PASS, Config.BOUNCE, Config.SPLIT];
        var layouts = [Config.LAYOUT_A, Config.LAYOUT_B, Config.LAYOUT_C, Config.LAYOUT_D];
        for (var v = 0; v < 4; v++) {
            Test.assertEqual(with("layout", v).layout, layouts[v]);
        }
        Test.assertEqual(with("layout", 4).layout, Config.LAYOUT_A);
        for (var v = 0; v < 3; v++) {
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
        var layout = PropertyUtils.getChoice("layout", 0, 4);
        try {
            Properties.setValue("layout", Config.LAYOUT_B);
            // Fire, the fourth of a button's choices.
            Properties.setValue("bUp", 3);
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

    // Layout D's defaults, its own keys, and its reset from the phone (#55).
    (:test)
    static function layoutDAndItsReset(logger as Test.Logger) as Boolean {
        var layout = PropertyUtils.getChoice("layout", 0, 4);
        try {
            Layouts.reset(Config.LAYOUT_D);
            Properties.setValue("layout", Config.LAYOUT_D);
            var cfg = new PremiumConfig();
            Check.equal(cfg.layout, Config.LAYOUT_D, "layout D");
            Test.assertEqual(cfg.buttons.toString(), [Input.RIGHT, Input.FIRE, Input.LEFT, Input.KICK].toString());
            // Turn left, the first of a button's choices, and fire.
            Properties.setValue("dUp", 0);
            Properties.setValue("dBack", 3);
            cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.LEFT, "D's UP as set");
            Check.equal(cfg.buttons[3], Input.FIRE, "D's BACK as set");
            Check.equal(cfg.buttons[1], Input.FIRE, "D's START as by default");
            Properties.setValue("dReset", 1);
            cfg = new PremiumConfig();
            Test.assertEqual(cfg.buttons.toString(), [Input.RIGHT, Input.FIRE, Input.LEFT, Input.KICK].toString());
            Check.equal(Properties.getValue("dUp") as Number, 1, "D's UP stored back");
            Check.equal(Properties.getValue("dBack") as Number, 2, "D's BACK stored back");
            Check.equal(Properties.getValue("dReset") as Number, 0, "the reset back to keep");
        } finally {
            // As it was, whatever failed.
            Layouts.reset(Config.LAYOUT_D);
            Properties.setValue("layout", layout);
        }
        return true;
    }

    // A button's four choices reach the game as actions, and a value no choice has, stored by an
    // older build, reads as the default (6.2, 16.1).
    (:test)
    static function aButtonsChoicesAndOldValues(logger as Test.Logger) as Boolean {
        var layout = PropertyUtils.getChoice("layout", 0, 4);
        try {
            Properties.setValue("layout", Config.LAYOUT_A);
            var actions = [Input.LEFT, Input.RIGHT, Input.KICK, Input.FIRE];
            for (var c = 0; c < 4; c++) {
                Check.equal(with("aBack", c).buttons[3], actions[c], "A's BACK, choice " + c);
            }
            Check.equal(with("aBack", 4).buttons[3], Input.KICK, "A's BACK, an old 4");
            Check.equal(with("aUp", 5).buttons[0], Input.LEFT, "A's UP, an old 5");
            Check.equal(with("aDown", -1).buttons[2], Input.FIRE, "A's DOWN, -1");
            Check.equal(with("tiltLevel", 4).tiltLevel, 1, "the level button, 4");
            Check.equal(with("tiltFire", 9).tiltFire, 2, "the fire button, 9");
        } finally {
            Properties.setValue("layout", layout);
        }
        return true;
    }

    // Tilt and tap mode's buttons; set to the same one on the phone, fire keeps it and the level
    // button takes the first of START, DOWN, UP and BACK that fire does not have, stored (#37).
    (:test)
    static function theTiltButtons(logger as Test.Logger) as Boolean {
        var level = PropertyUtils.getChoice("tiltLevel", 1, 4);
        var fire = PropertyUtils.getChoice("tiltFire", 2, 4);
        try {
            Properties.setValue("tiltFire", 2);
            for (var b = 0; b < 4; b++) {
                if (b != 2) {
                    Check.equal(with("tiltLevel", b).tiltLevel, b, "level on " + b);
                }
            }
            Properties.setValue("tiltLevel", 1);
            for (var b = 0; b < 4; b++) {
                if (b != 1) {
                    Check.equal(with("tiltFire", b).tiltFire, b, "fire on " + b);
                }
            }
            var besides = [1, 2, 1, 1];
            for (var b = 0; b < 4; b++) {
                Properties.setValue("tiltLevel", b);
                Properties.setValue("tiltFire", b);
                var cfg = new PremiumConfig();
                Check.equal(cfg.tiltFire, b, "fire keeps " + b);
                Check.equal(cfg.tiltLevel, besides[b], "level moves from " + b);
                Check.equal(Properties.getValue("tiltLevel") as Number, besides[b], "and is stored");
            }
        } finally {
            Properties.setValue("tiltLevel", level);
            Properties.setValue("tiltFire", fire);
        }
        return true;
    }

}
