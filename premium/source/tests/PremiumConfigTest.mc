import Toybox.Application.Properties;
import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Test;


// Every value of every setting, and what the game plays by for it (design/DESIGN.md, 16.1).
(:test)
class PremiumConfigTest {

    // The config with one setting at one value, the stored setting left as it was, and the level
    // and fire buttons and the layouts' buttons too, which the config may move (#37, #65, #69).
    private static function with(key as String, value as Number) as PremiumConfig {
        var was = PropertyUtils.getChoice(key, SettingRows.defaultOf(key), 99);
        var level = PropertyUtils.getChoice("tiltLevel", SettingRows.defaultOf("tiltLevel"), 99);
        var fire = PropertyUtils.getChoice("tiltFire", SettingRows.defaultOf("tiltFire"), 99);
        var buttons = layouts();
        Properties.setValue(key, value);
        var cfg = new PremiumConfig();
        Properties.setValue(key, was);
        Properties.setValue("tiltLevel", level);
        Properties.setValue("tiltFire", fire);
        setLayouts(buttons);
        return cfg;
    }

    // The four layouts' buttons as stored, A's four choices then B's, C's and D's.
    private static function layouts() as Array<Number> {
        var all = [] as Array<Number>;
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            all.addAll(layoutOf(l));
        }
        return all;
    }

    private static function layoutOf(l as Number) as Array<Number> {
        var choices = [] as Array<Number>;
        for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
            var key = Layouts.PREFIXES[l] + Layouts.BUTTONS[b];
            choices.add(PropertyUtils.getChoice(key, SettingRows.defaultOf(key), 99));
        }
        return choices;
    }

    private static function setLayouts(all as Array<Number>) as Void {
        for (var i = 0; i < all.size(); i++) {
            Properties.setValue(Layouts.PREFIXES[i / 4] + Layouts.BUTTONS[i % 4], all[i]);
        }
    }

    // The layouts' buttons as last read, kept as they were before a test, or none.
    private static function restoreSeen(record as Storage.ValueType?) as Void {
        restore(PremiumConfig.SEEN, record);
    }

    // A record kept in Storage put back as it was before a test, or none.
    private static function restore(key as String, record as Storage.ValueType?) as Void {
        if (record == null) {
            Storage.deleteValue(key);
        } else {
            Storage.setValue(key, record);
        }
    }

    // The level and fire buttons as stored.
    private static function tiltButtons() as Array<Number> {
        return [Properties.getValue("tiltLevel") as Number, Properties.getValue("tiltFire") as Number] as Array<Number>;
    }

    // Every layout at its default, read once, so that what was last read is the defaults.
    private static function allDefaults() as Void {
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            Layouts.reset(l);
        }
        new PremiumConfig();
    }

    // Whether a layout's choices give each action to exactly one button.
    private static function isWhole(choices as Array<Number>) as Boolean {
        for (var c = 0; c < Layouts.CHOICES.size(); c++) {
            if (choices.indexOf(c) < 0) {
                return false;
            }
        }
        return choices.size() == Layouts.CHOICES.size();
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

    // The assists, Auto-shield among them, act only with Auto mode on; off, each keeps its own
    // setting (13, #56, #70).
    (:test)
    static function autoModeGatesTheAssists(logger as Test.Logger) as Boolean {
        var keys = ["autoMode", "autoShoot", "autoRotate", "autoThrust", "shield"] as Array<String>;
        var was = [] as Array<Number>;
        for (var k = 0; k < keys.size(); k++) {
            was.add(PropertyUtils.getChoice(keys[k], SettingRows.defaultOf(keys[k]), SettingRows.valuesOf(SettingRows.indexOf(keys[k])).size()));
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
                // Auto-shield too: Auto mode off means no shield, whatever its own value (#70).
                var shields = [0, 1, 2, Config.PERMANENT];
                for (var v = 0; v < shields.size(); v++) {
                    Properties.setValue("shield", v);
                    var cfg = new PremiumConfig();
                    Check.equal(cfg.shield, mode == 1 ? shields[v] : 0, "Auto-shield " + v + " with Auto mode " + mode);
                    Test.assertEqual(cfg.timedShield(), mode == 1 && (v == 1 || v == 2));
                }
            }
            // Out of the box (#70): Auto mode on, Auto-shield 2 s, the other three off, so that a
            // watch with nothing stored plays with the shield and no other assist.
            Check.equal(SettingRows.defaultOf("autoMode"), 1, "Auto mode's default");
            Check.equal(SettingRows.defaultOf("shield"), 2, "Auto-shield's default");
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
        // Auto-shield acts with Auto mode on (#70).
        var auto = PropertyUtils.getChoice("autoMode", SettingRows.defaultOf("autoMode"), 2);
        try {
            Properties.setValue("autoMode", 1);
            for (var v = 0; v < 4; v++) {
                Test.assertEqual(with("range", v).range, ranges[v]);
                Test.assertEqual(with("shield", v).shield, shields[v]);
            }
        } finally {
            Properties.setValue("autoMode", auto);
        }
        return true;
    }

    // A layout's buttons come from its own keys, and a reset set on the phone puts them back and is
    // itself put back to keep (16.3).
    (:test)
    static function presetsAndTheirReset(logger as Test.Logger) as Boolean {
        var layout = PropertyUtils.getChoice("layout", 0, 4);
        var record = Storage.getValue(PremiumConfig.SEEN);
        try {
            allDefaults();
            Properties.setValue("layout", Config.LAYOUT_B);
            // Fire, the fourth of a button's choices: BACK, which had it, takes UP's thrust (#65).
            Properties.setValue("bUp", 3);
            var cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.FIRE, "B's UP as set");
            Check.equal(cfg.buttons[1], Input.RIGHT, "B's START as by default");
            Check.equal(cfg.buttons[3], Input.KICK, "B's BACK, UP's thrust");
            Properties.setValue("bReset", 1);
            cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.KICK, "B's UP reset");
            Check.equal(Properties.getValue("bReset") as Number, 0, "the reset back to keep");
        } finally {
            restoreSeen(record);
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
        var record = Storage.getValue(PremiumConfig.SEEN);
        try {
            Layouts.reset(Config.LAYOUT_D);
            Properties.setValue("layout", Config.LAYOUT_D);
            var cfg = new PremiumConfig();
            Check.equal(cfg.layout, Config.LAYOUT_D, "layout D");
            Test.assertEqual(cfg.buttons.toString(), [Input.RIGHT, Input.FIRE, Input.LEFT, Input.KICK].toString());
            // Turn left, the first of a button's choices, on UP, and UP's turn right on DOWN.
            Properties.setValue("dUp", 0);
            Properties.setValue("dDown", 1);
            cfg = new PremiumConfig();
            Check.equal(cfg.buttons[0], Input.LEFT, "D's UP as set");
            Check.equal(cfg.buttons[2], Input.RIGHT, "D's DOWN as set");
            Check.equal(cfg.buttons[1], Input.FIRE, "D's START as by default");
            Properties.setValue("dReset", 1);
            cfg = new PremiumConfig();
            Test.assertEqual(cfg.buttons.toString(), [Input.RIGHT, Input.FIRE, Input.LEFT, Input.KICK].toString());
            Check.equal(Properties.getValue("dUp") as Number, 1, "D's UP stored back");
            Check.equal(Properties.getValue("dDown") as Number, 0, "D's DOWN stored back");
            Check.equal(Properties.getValue("dReset") as Number, 0, "the reset back to keep");
        } finally {
            restoreSeen(record);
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
        var record = Storage.getValue(PremiumConfig.SEEN);
        try {
            allDefaults();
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
            restoreSeen(record);
            Properties.setValue("layout", layout);
        }
        return true;
    }

    // Tilt and tap mode's buttons, each on any button the other has not (#37).
    (:test)
    static function theTiltButtons(logger as Test.Logger) as Boolean {
        var level = PropertyUtils.getChoice("tiltLevel", 1, 4);
        var fire = PropertyUtils.getChoice("tiltFire", 2, 4);
        var record = Storage.getValue(PremiumConfig.TILT_SEEN);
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
        } finally {
            restore(PremiumConfig.TILT_SEEN, record);
            Properties.setValue("tiltLevel", level);
            Properties.setValue("tiltFire", fire);
        }
        return true;
    }

    // Set to the same button on the phone, the one the phone changed keeps it and the other takes
    // the button that one had: the two swap, for every pair and either button changed (#69).
    (:test)
    static function thePhonesTiltChangeKeepsItsButton(logger as Test.Logger) as Boolean {
        for (var l = 0; l < 4; l++) {
            for (var f = 0; f < 4; f++) {
                if (l == f) {
                    continue;
                }
                var seen = [l, f] as Array<Number>;
                Test.assertEqual(PremiumConfig.apart(f, f, seen).toString(), [f, l].toString());
                Test.assertEqual(PremiumConfig.apart(l, l, seen).toString(), [f, l].toString());
                // Apart, nothing moves.
                for (var b = 0; b < 4; b++) {
                    if (b != f) {
                        Test.assertEqual(PremiumConfig.apart(b, f, seen).toString(), [b, f].toString());
                    }
                }
            }
        }
        return true;
    }

    // With nothing read before, or both changed to one button, fire keeps it and the level button
    // takes the first of START, DOWN, UP and BACK that fire does not have (#37, #69).
    (:test)
    static function withNoTiltRecordFireKeepsIt(logger as Test.Logger) as Boolean {
        var besides = [1, 2, 1, 1];
        for (var b = 0; b < 4; b++) {
            Test.assertEqual(PremiumConfig.apart(b, b, null).toString(), [besides[b], b].toString());
        }
        // Both changed, from START and DOWN to UP.
        Test.assertEqual(PremiumConfig.apart(0, 0, [1, 2] as Array<Number>).toString(), [1, 0].toString());
        return true;
    }

    // The phone's change made apart as the settings are read and stored, so that the watch's menu,
    // the phone and the next read show it; with no record, fire keeps the button (#37, #69).
    (:test)
    static function thePhonesTiltButtonsAreMadeApartAndStored(logger as Test.Logger) as Boolean {
        var level = PropertyUtils.getChoice("tiltLevel", 1, 4);
        var fire = PropertyUtils.getChoice("tiltFire", 2, 4);
        var record = Storage.getValue(PremiumConfig.TILT_SEEN);
        try {
            // Read START and DOWN; the phone gives the level button DOWN: fire takes START.
            Properties.setValue("tiltLevel", 1);
            Properties.setValue("tiltFire", 2);
            new PremiumConfig();
            Test.assertEqual((Storage.getValue(PremiumConfig.TILT_SEEN) as Array<Number>).toString(), [1, 2].toString());
            Properties.setValue("tiltLevel", 2);
            var cfg = new PremiumConfig();
            Test.assertEqual([cfg.tiltLevel, cfg.tiltFire].toString(), [2, 1].toString());
            Test.assertEqual(tiltButtons().toString(), [2, 1].toString());
            Test.assertEqual((Storage.getValue(PremiumConfig.TILT_SEEN) as Array<Number>).toString(), [2, 1].toString());
            // The phone gives the fire button BACK, then the level button's, DOWN: level takes BACK.
            Properties.setValue("tiltFire", 3);
            new PremiumConfig();
            Properties.setValue("tiltFire", 2);
            cfg = new PremiumConfig();
            Test.assertEqual([cfg.tiltLevel, cfg.tiltFire].toString(), [3, 2].toString());
            Test.assertEqual(tiltButtons().toString(), [3, 2].toString());
            // Read again, nothing moves.
            new PremiumConfig();
            Test.assertEqual(tiltButtons().toString(), [3, 2].toString());
            // With nothing read before, fire keeps it and the level button moves, stored.
            var besides = [1, 2, 1, 1];
            for (var b = 0; b < 4; b++) {
                Storage.deleteValue(PremiumConfig.TILT_SEEN);
                Properties.setValue("tiltLevel", b);
                Properties.setValue("tiltFire", b);
                cfg = new PremiumConfig();
                Check.equal(cfg.tiltFire, b, "fire keeps " + b);
                Check.equal(cfg.tiltLevel, besides[b], "level moves from " + b);
                Test.assertEqual(tiltButtons().toString(), [besides[b], b].toString());
                Test.assert(PremiumConfig.tiltSeen() != null);
            }
            // What is kept and is not two different buttons counts as nothing read.
            Storage.setValue(PremiumConfig.TILT_SEEN, [1] as Array<Storage.ValueType>);
            Test.assert(PremiumConfig.tiltSeen() == null);
            Storage.setValue(PremiumConfig.TILT_SEEN, [2, 2] as Array<Storage.ValueType>);
            Test.assert(PremiumConfig.tiltSeen() == null);
            Storage.setValue(PremiumConfig.TILT_SEEN, [1, 4] as Array<Storage.ValueType>);
            Test.assert(PremiumConfig.tiltSeen() == null);
            // Read with such a record and the two on one button, fire keeps it and the level button
            // moves, stored, as with none.
            Storage.setValue(PremiumConfig.TILT_SEEN, [2, 2] as Array<Storage.ValueType>);
            Properties.setValue("tiltLevel", 3);
            Properties.setValue("tiltFire", 3);
            cfg = new PremiumConfig();
            Test.assertEqual([cfg.tiltLevel, cfg.tiltFire].toString(), [besides[3], 3].toString());
            Test.assertEqual(tiltButtons().toString(), [besides[3], 3].toString());
            Test.assertEqual((Storage.getValue(PremiumConfig.TILT_SEEN) as Array<Number>).toString(), [besides[3], 3].toString());
        } finally {
            restore(PremiumConfig.TILT_SEEN, record);
            Properties.setValue("tiltLevel", level);
            Properties.setValue("tiltFire", fire);
        }
        return true;
    }

    // The presets give each action to exactly one button, and a whole layout is left as it is (#65).
    (:test)
    static function thePresetsAreWhole(logger as Test.Logger) as Boolean {
        for (var l = 0; l < Layouts.DEFAULTS.size(); l++) {
            Test.assertMessage(isWhole(Layouts.DEFAULTS[l]), "preset " + l);
            Test.assertEqual(PremiumConfig.whole(Layouts.DEFAULTS[l], null).toString(), Layouts.DEFAULTS[l].toString());
            Test.assertEqual(PremiumConfig.whole(Layouts.DEFAULTS[l], Layouts.DEFAULTS[(l + 1) % 4]).toString(),
                Layouts.DEFAULTS[l].toString());
        }
        return true;
    }

    // A button the phone changed keeps its choice, and the button that had the choice takes the one
    // it gave up: the two swap, for every button and choice of every preset (#65).
    (:test)
    static function thePhonesChangeKeepsItsButton(logger as Test.Logger) as Boolean {
        for (var l = 0; l < Layouts.DEFAULTS.size(); l++) {
            var seen = Layouts.DEFAULTS[l];
            for (var b = 0; b < 4; b++) {
                for (var c = 0; c < 4; c++) {
                    var choices = seen.slice(0, null);
                    choices[b] = c;
                    var want = choices.slice(0, null);
                    var holder = seen.indexOf(c);
                    want[holder] = seen[b];
                    var got = PremiumConfig.whole(choices, seen);
                    Test.assertMessage(got.toString().equals(want.toString()),
                        "preset " + l + ", button " + b + ", choice " + c + ": " + got.toString());
                }
            }
        }
        // Two changed to one choice: the first in order keeps it, the others take the free ones.
        Test.assertEqual(PremiumConfig.whole([3, 3, 3, 2], [0, 1, 3, 2]).toString(), [3, 0, 1, 2].toString());
        return true;
    }

    // With nothing read before, the buttons are made whole in order UP, START, DOWN, BACK, a later
    // button with an earlier one's choice taking the first choice no button has (#65).
    (:test)
    static function withNothingSeenInOrder(logger as Test.Logger) as Boolean {
        Test.assertEqual(PremiumConfig.whole([0, 1, 0, 2], null).toString(), [0, 1, 3, 2].toString());
        Test.assertEqual(PremiumConfig.whole([3, 3, 0, 2], null).toString(), [3, 1, 0, 2].toString());
        Test.assertEqual(PremiumConfig.whole([2, 2, 1, 1], null).toString(), [2, 0, 1, 3].toString());
        Test.assertEqual(PremiumConfig.whole([3, 3, 3, 3], null).toString(), [3, 0, 1, 2].toString());
        return true;
    }

    // A layout the phone set with an action on two buttons is made whole as the settings are read,
    // and stored, so that the watch's menu and the next read show it; any layout, not only the one
    // in play (#65).
    (:test)
    static function thePhonesLayoutIsMadeWholeAndStored(logger as Test.Logger) as Boolean {
        var layout = PropertyUtils.getChoice("layout", 0, 4);
        var record = Storage.getValue(PremiumConfig.SEEN);
        var was = layouts();
        try {
            allDefaults();
            Properties.setValue("layout", Config.LAYOUT_A);
            // DOWN to turn left, UP's: UP takes DOWN's fire.
            Properties.setValue("aDown", 0);
            // C's BACK to fire, START's: START takes BACK's turn right.
            Properties.setValue("cBack", 3);
            var cfg = new PremiumConfig();
            Test.assertEqual(cfg.buttons.toString(), [Input.FIRE, Input.RIGHT, Input.LEFT, Input.KICK].toString());
            Test.assertEqual(layoutOf(Config.LAYOUT_A).toString(), [3, 1, 0, 2].toString());
            Test.assertEqual(layoutOf(Config.LAYOUT_C).toString(), [2, 1, 0, 3].toString());
            // What was read is kept, as stored.
            Test.assertEqual((Storage.getValue(PremiumConfig.SEEN) as Array<Number>).toString(), layouts().toString());
            // Read again, nothing moves.
            new PremiumConfig();
            Test.assertEqual(layoutOf(Config.LAYOUT_A).toString(), [3, 1, 0, 2].toString());
            // With nothing read before, a stored layout from an older build is made whole in order:
            // UP keeps turn left, and DOWN takes the first choice free, fire.
            Layouts.reset(Config.LAYOUT_A);
            Properties.setValue("aDown", 0);
            Storage.deleteValue(PremiumConfig.SEEN);
            cfg = new PremiumConfig();
            Test.assertEqual(cfg.buttons.toString(), [Input.LEFT, Input.RIGHT, Input.FIRE, Input.KICK].toString());
            Test.assertEqual(layoutOf(Config.LAYOUT_A).toString(), [0, 1, 3, 2].toString());
            Test.assert(PremiumConfig.seen() != null);
            // What is kept and is not sixteen choices counts as nothing read.
            Storage.setValue(PremiumConfig.SEEN, [0, 1, 2] as Array<Storage.ValueType>);
            Test.assert(PremiumConfig.seen() == null);
            Storage.setValue(PremiumConfig.SEEN, [0, 1, 3, 9, 2, 1, 0, 3, 2, 3, 0, 1, 1, 3, 0, 2] as Array<Storage.ValueType>);
            Test.assert(PremiumConfig.seen() == null);
        } finally {
            restoreSeen(record);
            setLayouts(was);
            Properties.setValue("layout", layout);
        }
        return true;
    }

}
