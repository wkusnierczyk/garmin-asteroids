import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;


(:test)
class MenuTest {

    // Rows are made from (row, value, premium), so any build can check both editions' (16.3). Lite
    // shows Premium's defaults, but Auto-shield off (#56, #70).
    (:test)
    static function litesRowsShowPremiumsDefaultsLocked(logger as Test.Logger) as Boolean {
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            var key = SettingRows.KEYS[row];
            var value = key.equals("shield") ? 0 : SettingRows.DEFAULTS[row];
            Check.equal(SettingsMenu.valueOf(row, false), value, key);
            var plain = SettingsMenu.subLabel(row, value, true);
            Test.assertEqual(SettingsMenu.subLabel(row, value, false), plain + " · Premium");
        }
        // Premium out of the box (#70): Auto mode on, Auto-shield 2 s, the other three assists off.
        Check.equal(SettingRows.defaultOf("autoMode"), 1, "Premium's Auto mode on by default");
        Check.equal(SettingRows.defaultOf("shield"), 2, "Premium's Auto-shield 2 s by default");
        Check.equal(SettingRows.defaultOf("autoShoot"), 0, "Auto-shoot off by default");
        Check.equal(SettingRows.defaultOf("autoRotate"), 0, "Auto-rotate off by default");
        Check.equal(SettingRows.defaultOf("autoThrust"), 0, "Auto-thrust off by default");
        return true;
    }

    // A change from the phone that takes rows away from under the focus: the focus goes to the row
    // that governs them, never past the end (#56).
    (:test)
    static function theFocusFollowsAChangeFromThePhone(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium()) {
            return true;
        }
        var was = SettingsMenu.valueOfKey("autoMode", true);
        var shieldWas = SettingsMenu.valueOfKey("shield", true);
        try {
            Properties.setValue("autoMode", 1);
            Properties.setValue("shield", 2);
            var view = new SettingsMenuView("Settings", null);
            SettingsMenu.open = view;
            var size = view.items().size();
            view.focusOn(size - 1);
            Test.assertEqual(itemOf(view, size - 1).getId() as String, SettingsMenu.RESET_BEST_ID);
            // As the system calls it for a change made on the phone.
            Properties.setValue("autoMode", 0);
            (Application.getApp() as App).onSettingsChanged();
            Check.equal(view.items().size(), size - 6, "the four assists, recharge and bounce gone");
            Check.equal(view.focused(), view.findItemById("autoMode"), "the focus on Auto mode");
            Test.assert(view.focused() < view.items().size());
            // Nothing changed, nothing moves.
            view.focusOn(2);
            (Application.getApp() as App).onSettingsChanged();
            Check.equal(view.focused(), 2, "the focus where it was");
        } finally {
            SettingsMenu.open = null;
            Properties.setValue("autoMode", was);
            Properties.setValue("shield", shieldWas);
        }
        return true;
    }

    // The ids of a menu's rows, as it shows them.
    private static function idsOf(view as SettingsMenuView) as String {
        var ids = [] as Array<String>;
        for (var i = 0; view.getItem(i) != null; i++) {
            ids.add(itemOf(view, i).getId() as String);
        }
        return ids.toString();
    }

    // The ids the rows of a list of items have.
    private static function idsFor(items as Array<Number>) as String {
        var ids = [] as Array<String>;
        for (var i = 0; i < items.size(); i++) {
            ids.add(SettingsMenu.itemFor(items[i], false).getId() as String);
        }
        return ids.toString();
    }

    // Lite's teaser (16.3, #56, #70): Auto mode on and locked, the four assists below it each off and
    // locked, Auto-shield the fourth, and so no recharge or bounce; Thrust and Kick fires, as in
    // buttons mode.
    (:test)
    static function litesTeaser(logger as Test.Logger) as Boolean {
        var main = SettingsMenu.mainItems(false);
        var auto = main.indexOf(SettingRows.indexOf("autoMode"));
        Test.assert(auto > 0);
        var assists = ["autoShoot", "autoRotate", "autoThrust", "shield"] as Array<String>;
        for (var i = 0; i < assists.size(); i++) {
            var row = SettingRows.indexOf(assists[i]);
            Check.equal(main[auto + 1 + i], row, assists[i] + " below Auto mode");
            Test.assertEqual(text(SettingsMenu.itemFor(row, false).getSubLabel()), "Off · Premium");
        }
        Test.assertEqual(text(SettingsMenu.itemFor(SettingRows.indexOf("autoMode"), false).getSubLabel()), "On · Premium");
        Test.assertEqual(text(SettingsMenu.itemFor(SettingRows.indexOf("shield"), false).getLabel()), "Auto-shield");
        Check.equal(main[auto + 5], SettingRows.indexOf("asteroids"), "no recharge or bounce: Rocks next");
        Test.assert(main.indexOf(SettingRows.indexOf("recharge")) < 0 && main.indexOf(SettingRows.indexOf("bounce")) < 0);
        Test.assert(main.indexOf(SettingRows.indexOf("thrust")) > 0 && main.indexOf(SettingRows.indexOf("kickTiming")) > 0);
        // Fire, with the weapons' rows before Shot range, never hidden: Single, as Lite plays (6.4, #60).
        var fire = SettingRows.indexOf("fireMode");
        Check.equal(main[main.indexOf(fire) + 1], SettingRows.indexOf("range"), "Fire before Shot range");
        Test.assertEqual(text(SettingsMenu.itemFor(fire, false).getSubLabel()), "Single · Premium");
        if (!Edition.isPremium()) {
            Test.assertEqual(idsOf(new SettingsMenuView("Settings", null)), idsFor(main));
        }
        return true;
    }

    // Premium's rows that cannot act are hidden, and come back in their place (16.3, #56, #70): the
    // four assists with Auto mode off, recharge and bounce with Auto-shield off or Auto mode off,
    // recharge with a permanent shield too, Thrust and Kick fires in tilt and tap mode. The open menu follows select at once, and a change
    // from the phone too.
    (:test)
    static function rowsThatCannotActAreHidden(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium()) {
            return true;
        }
        var keys = ["autoMode", "shield", "steer"] as Array<String>;
        var was = [] as Array<Number>;
        for (var k = 0; k < keys.size(); k++) {
            was.add(SettingsMenu.valueOfKey(keys[k], true));
        }
        try {
            Properties.setValue("autoMode", 0);
            Properties.setValue("shield", 0);
            Properties.setValue("steer", 0);
            var view = new SettingsMenuView("Settings", null);
            SettingsMenu.open = view;
            var main = SettingsMenu.mainItems(true);
            Test.assertEqual(idsOf(view), idsFor(main));
            Test.assertEqual(view.items().toString(), main.toString());
            var gone = ["autoShoot", "autoRotate", "autoThrust", "shield", "recharge", "bounce"] as Array<String>;
            for (var i = 0; i < gone.size(); i++) {
                Test.assertMessage(view.findItemById(gone[i]) < 0, gone[i] + " hidden");
            }
            var auto = view.findItemById("autoMode");
            var size = view.items().size();

            // Auto mode on: the four assists below it, Auto-shield off and so no recharge or bounce,
            // the rows above it where they were.
            SettingsMenu.step("autoMode");
            Check.equal(view.findItemById("autoMode"), auto, "Auto mode in its place");
            Check.equal(view.findItemById("autoShoot"), auto + 1, "Auto-shoot");
            Check.equal(view.findItemById("autoRotate"), auto + 2, "Auto-rotate");
            Check.equal(view.findItemById("autoThrust"), auto + 3, "Auto-thrust");
            Check.equal(view.findItemById("shield"), auto + 4, "Auto-shield");
            Test.assert(view.findItemById("recharge") < 0 && view.findItemById("bounce") < 0);
            Check.equal(view.items().size(), size + 4, "four rows more");
            Check.equal(view.focused(), auto, "the focus on Auto mode");
            Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));
            Test.assertEqual(text(itemOf(view, auto).getSubLabel()), "On");

            // Auto-shield on: its recharge and bounce below it.
            SettingsMenu.step("shield");
            var shield = view.findItemById("shield");
            Check.equal(shield, auto + 4, "Auto-shield after the other assists");
            Check.equal(view.findItemById("recharge"), shield + 1, "recharge");
            Check.equal(view.findItemById("bounce"), shield + 2, "bounce");
            Check.equal(view.focused(), shield, "the focus on Auto-shield");
            Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));

            // 2 s, then permanent: a permanent shield never recharges, so recharge goes, bounce stays.
            SettingsMenu.step("shield");
            Check.equal(view.findItemById("recharge"), shield + 1, "recharge with 2 s");
            SettingsMenu.step("shield");
            Test.assertMessage(view.findItemById("recharge") < 0, "recharge hidden with a permanent shield");
            Check.equal(view.findItemById("bounce"), shield + 1, "bounce with a permanent shield");
            Check.equal(view.focused(), shield, "the focus on Auto-shield");
            Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));
            // Off, then 1 s again: both go, and both come back.
            SettingsMenu.step("shield");
            Test.assert(view.findItemById("recharge") < 0 && view.findItemById("bounce") < 0);
            SettingsMenu.step("shield");
            Check.equal(view.findItemById("recharge"), shield + 1, "recharge back");
            Check.equal(view.findItemById("bounce"), shield + 2, "bounce back");
            Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));

            // Auto mode off with Auto-shield on: the four assists, recharge and bounce all go.
            SettingsMenu.step("autoMode");
            for (var i = 0; i < gone.size(); i++) {
                Test.assertMessage(view.findItemById(gone[i]) < 0, gone[i] + " hidden with Auto mode off");
            }
            Check.equal(view.items().size(), size, "as many rows as with everything off");
            Check.equal(view.focused(), auto, "the focus on Auto mode");
            Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));
            // And on again: Auto-shield comes back with its recharge and bounce.
            SettingsMenu.step("autoMode");
            Check.equal(view.findItemById("shield"), auto + 4, "Auto-shield back");
            Check.equal(view.findItemById("bounce"), auto + 6, "bounce back");
            Check.equal(view.items().size(), size + 6, "six rows more");

            // Tilt and tap: Thrust and Kick fires go, the mode's submenu stays in its place.
            if (Edition.hasAccelerometer()) {
                Test.assert(view.findItemById("thrust") == 2 && view.findItemById("kickTiming") == 3);
                SettingsMenu.step("steer");
                Test.assert(view.findItemById("thrust") < 0 && view.findItemById("kickTiming") < 0);
                Check.equal(view.focused(), 0, "the focus on Control mode");
                Check.equal(view.findItemById(SettingsMenu.MODE_ID), 1, "the mode's submenu in its place");
                Test.assertEqual(text(itemOf(view, 1).getLabel()), "Tilt and tap");
                Test.assertEqual(idsOf(view), idsFor(SettingsMenu.mainItems(true)));
                SettingsMenu.step("steer");
                Check.equal(view.findItemById("thrust"), 2, "Thrust back in its place");
                Check.equal(view.findItemById("kickTiming"), 3, "Kick fires back in its place");
            }

            // A change from the phone: Auto mode and the shield off again.
            Properties.setValue("autoMode", 0);
            Properties.setValue("shield", 0);
            SettingsMenu.refresh();
            Test.assertEqual(idsOf(view), idsFor(main));
            Test.assertEqual(view.items().toString(), main.toString());
            Check.equal(view.items().size(), size, "as many rows as at first");
        } finally {
            SettingsMenu.open = null;
            for (var k = 0; k < keys.size(); k++) {
                Properties.setValue(keys[k], was[k]);
            }
        }
        return true;
    }

    // Select on a locked row sets out to write nothing. In Lite a write would fail by itself,
    // the property being undeclared, so it is the attempt that is watched.
    (:test)
    static function selectWritesOnlyLiveRows(logger as Test.Logger) as Boolean {
        // A layout's button swaps with another, and the level and fire buttons with each other, so
        // all the way round one button leaves the others moved (#65, #69): they are put back at the
        // end.
        var layouts = layoutChoices();
        var tilts = [SettingsMenu.valueOfKey("tiltLevel", Edition.isPremium()),
            SettingsMenu.valueOfKey("tiltFire", Edition.isPremium())] as Array<Number>;
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            SettingsMenu.tried = null;
            var was = SettingsMenu.valueOf(row, Edition.isPremium());
            SettingsMenu.step(SettingRows.KEYS[row]);
            Test.assertEqual(SettingsMenu.tried != null, Edition.isPremium());
            // All the way round, so that the test leaves the settings as they were.
            if (Edition.isPremium()) {
                for (var i = 0; i < 9 && SettingsMenu.valueOf(row, true) != was; i++) {
                    SettingsMenu.step(SettingRows.KEYS[row]);
                }
                Check.equal(SettingsMenu.valueOf(row, true), was, SettingRows.KEYS[row] + " back as it was");
            }
        }
        if (Edition.isPremium()) {
            setLayoutChoices(layouts);
            Properties.setValue("tiltLevel", tilts[0]);
            Properties.setValue("tiltFire", tilts[1]);
            (Application.getApp() as App).onSettingsChanged();
        }
        return true;
    }

    // The four layouts' buttons as the menu shows them, A's four choices then B's, C's and D's.
    private static function layoutChoices() as Array<Number> {
        var all = [] as Array<Number>;
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                all.add(SettingsMenu.valueOfKey(Layouts.PREFIXES[l] + Layouts.BUTTONS[b], Edition.isPremium()));
            }
        }
        return all;
    }

    private static function setLayoutChoices(all as Array<Number>) as Void {
        for (var i = 0; i < all.size(); i++) {
            Properties.setValue(Layouts.PREFIXES[i / 4] + Layouts.BUTTONS[i % 4], all[i]);
        }
    }

    // On the watch a button's new choice swaps with the button that had it, so a layout gives each
    // action to exactly one button at every step, and the rows of both show it (6.2, 16.3, #65). In
    // Lite nothing moves: layout A is fixed.
    (:test)
    static function aChoiceSwapsWithTheButtonThatHadIt(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium()) {
            Check.equal(SettingsMenu.step("aUp") ? 1 : 0, 0, "Lite's step");
            Test.assertEqual(layoutChoices().slice(0, 4).toString(), Layouts.DEFAULTS[0].toString());
            return true;
        }
        var layout = SettingsMenu.valueOfKey("layout", true);
        var was = layoutChoices();
        var view = new SettingsMenuView("Customise layout A", SettingsMenu.layoutItems(Config.LAYOUT_A));
        try {
            Layouts.reset(Config.LAYOUT_A);
            Properties.setValue("layout", Config.LAYOUT_A);
            SettingsMenu.open = view;
            view.refresh();
            var names = ["Turn left", "Turn right", "Thrust", "Fire"] as Array<String>;
            // Each button all the way round, each step a swap.
            for (var b = 0; b < 4; b++) {
                for (var n = 0; n < 4; n++) {
                    var before = layoutChoices().slice(0, 4);
                    var next = (before[b] + 1) % 4;
                    var holder = before.indexOf(next);
                    SettingsMenu.step("a" + Layouts.BUTTONS[b]);
                    var after = layoutChoices().slice(0, 4);
                    var want = before.slice(0, null);
                    want[b] = next;
                    want[holder] = before[b];
                    Test.assertMessage(after.toString().equals(want.toString()),
                        "button " + b + ", step " + n + ": " + after.toString());
                    for (var c = 0; c < 4; c++) {
                        Test.assertMessage(after.indexOf(c) >= 0, "choice " + c + " on a button");
                        Test.assertEqual(text(itemOf(view, c).getSubLabel()), names[after[c]]);
                    }
                }
            }
            // From the default, UP to fire takes three steps, and the third swaps with DOWN, which
            // fires by default: DOWN takes UP's thrust.
            Layouts.reset(Config.LAYOUT_A);
            SettingsMenu.step("aUp");
            SettingsMenu.step("aUp");
            Test.assertEqual(layoutChoices().slice(0, 4).toString(), [2, 0, 3, 1].toString());
            SettingsMenu.step("aUp");
            Test.assertEqual(layoutChoices().slice(0, 4).toString(), [3, 0, 2, 1].toString());
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Fire");
            Test.assertEqual(text(itemOf(view, 2).getSubLabel()), "Thrust");
            // The game plays by it at once.
            Test.assertEqual(SettingsMenu.game().cfg.buttons.toString(),
                [Input.FIRE, Input.LEFT, Input.KICK, Input.RIGHT].toString());
        } finally {
            SettingsMenu.open = null;
            setLayoutChoices(was);
            Properties.setValue("layout", layout);
            (Application.getApp() as App).onSettingsChanged();
        }
        return true;
    }

    (:test)
    static function everySettingHasItsDefaultAmongItsValues(logger as Test.Logger) as Boolean {
        Check.equal(SettingRows.DEFAULTS.size(), SettingRows.KEYS.size(), "defaults");
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            Test.assert(SettingRows.DEFAULTS[row] < SettingRows.valuesOf(row).size());
        }
        return true;
    }

    // A label or a resource, as the watch shows it.
    private static function text(label as Object?) as String {
        if (label instanceof String) {
            return label as String;
        }
        return Application.loadResource(label as ResourceId) as String;
    }

    private static function itemOf(view as SettingsMenuView, i as Number) as WatchUi.MenuItem {
        return view.getItem(i) as WatchUi.MenuItem;
    }

    // The watch's menu (16.3): Control mode first, then the mode's submenu, the other settings,
    // Reset best score last, and no About (#67); Buttons holds the layout and Customise layout <current>, which holds the four buttons and
    // Reset to defaults; the layouts' resets are the phone's alone. Lite shows the same, locked, its
    // own way in buttons mode.
    (:test)
    static function theMenusTree(logger as Test.Logger) as Boolean {
        var premium = Edition.isPremium();
        var main = SettingsMenu.mainItems(false);
        var at = Edition.hasAccelerometer() ? 1 : 0;
        if (at == 1) {
            Check.equal(main[0], SettingRows.indexOf("steer"), "Control mode first");
        }
        Check.equal(main[at], SettingsMenu.MODE, "the mode's submenu next");
        Check.equal(main[at + 1], SettingRows.indexOf("thrust"), "then the rest");
        Check.equal(main[main.size() - 1], SettingsMenu.RESET_BEST, "Reset best score last");
        for (var i = 0; i < main.size(); i++) {
            if (main[i] >= 0) {
                Test.assertMessage(!SettingsMenu.inSubmenu(SettingRows.KEYS[main[i]]), SettingRows.KEYS[main[i]]);
            }
        }
        // Each layout's buttons and reset, the layout, nose up and the tilt buttons are in submenus or
        // the phone's; Lite hides the shield's recharge and bounce.
        Check.equal(main.size(), SettingRows.KEYS.size() - 24 + 2 - (1 - at) * 2 - 2, "every other row");
        // In either edition, a row shows in the main list when it is in no submenu and can act.
        var mains = [false, premium] as Array<Boolean>;
        for (var e = 0; e < mains.size(); e++) {
            var list = SettingsMenu.mainItems(mains[e]);
            for (var row = 0; row < SettingRows.KEYS.size(); row++) {
                var key = SettingRows.KEYS[row];
                Test.assertMessage((list.indexOf(row) >= 0) == (!SettingsMenu.inSubmenu(key) && SettingsMenu.shown(key, mains[e])), key);
            }
        }
        Test.assertEqual(SettingsMenu.modeItems(false).toString(),
            [SettingRows.indexOf("layout"), SettingsMenu.CUSTOMISE].toString());
        var b = SettingsMenu.layoutItems(Config.LAYOUT_B);
        Test.assertEqual(b.toString(), [SettingRows.indexOf("bUp"), SettingRows.indexOf("bStart"),
            SettingRows.indexOf("bDown"), SettingRows.indexOf("bBack"), SettingsMenu.RESET - 1].toString());
        Test.assertEqual(SettingsMenu.itemFor(SettingsMenu.RESET - 1, premium).getId() as String, "bReset");
        Test.assertEqual(text(SettingsMenu.labelOf(SettingsMenu.RESET - 1, premium)), "Reset to defaults");
        var d = SettingsMenu.layoutItems(Config.LAYOUT_D);
        Test.assertEqual(d.toString(), [SettingRows.indexOf("dUp"), SettingRows.indexOf("dStart"),
            SettingRows.indexOf("dDown"), SettingRows.indexOf("dBack"), SettingsMenu.RESET - 3].toString());
        Test.assertEqual(SettingsMenu.itemFor(SettingsMenu.RESET - 3, premium).getId() as String, "dReset");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("dUp"))), "UP");
        Test.assertEqual(SettingRows.valuesOf(SettingRows.indexOf("layout")).size(), 4);
        Test.assertEqual(text(SettingsMenu.itemFor(SettingsMenu.RESET, false).getSubLabel()), "Premium");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("bStart"))), "START");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("noseUp"))), "Nose up");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("tiltLevel"))), "Level button");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("tiltFire"))), "Fire button");
        Test.assertEqual(text(SettingsMenu.nameOf(SettingRows.indexOf("layout"))), "Button layout");
        // Lite: buttons mode and layout A, fixed.
        Test.assertEqual(text(SettingsMenu.labelOf(SettingsMenu.MODE, false)), "Buttons");
        Test.assertEqual(text(SettingsMenu.labelOf(SettingsMenu.CUSTOMISE, false)), "Customise layout A");
        return true;
    }

    // Control mode puts the submenu of the mode it is set to in the same place, and Button layout
    // names the layout Customise opens (16.3). Premium's settings only.
    (:test)
    static function theSubmenusFollowTheirSettings(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium() || !Edition.hasAccelerometer()) {
            return true;
        }
        var steer = SettingsMenu.valueOfKey("steer", true);
        var layout = SettingsMenu.valueOfKey("layout", true);
        var view = new SettingsMenuView("Settings", null);
        try {
            Properties.setValue("steer", 0);
            Properties.setValue("layout", Config.LAYOUT_A);
            SettingsMenu.open = view;
            view.refresh();
            Test.assertEqual(text(itemOf(view, 1).getLabel()), "Buttons");
            Test.assertEqual(itemOf(view, 1).getId() as String, SettingsMenu.MODE_ID);
            SettingsMenu.step("steer");
            Test.assertEqual(text(itemOf(view, 1).getLabel()), "Tilt and tap");
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Tilt and tap");
            Test.assertEqual(SettingsMenu.modeItems(true).toString(),
                [SettingRows.indexOf("noseUp"), SettingRows.indexOf("tiltLevel"),
                    SettingRows.indexOf("tiltFire")].toString());
            var tilt = new SettingsMenuView("Tilt and tap", SettingsMenu.modeItems(true));
            Test.assertEqual(text(itemOf(tilt, 0).getLabel()), "Nose up");
            Test.assertEqual(text(itemOf(tilt, 0).getSubLabel()),
                SettingsMenu.valueOfKey("noseUp", true) == 1 ? "Fire" : "Brake");
            SettingsMenu.step("steer");
            Test.assertEqual(text(itemOf(view, 1).getLabel()), "Buttons");
            var buttons = new SettingsMenuView("Buttons", SettingsMenu.modeItems(true));
            SettingsMenu.open = buttons;
            SettingsMenu.step("layout");
            Test.assertEqual(text(itemOf(buttons, 1).getLabel()), "Customise layout B");
        } finally {
            SettingsMenu.open = null;
            Properties.setValue("steer", steer);
            Properties.setValue("layout", layout);
        }
        return true;
    }

    // Reset to defaults puts the layout's buttons back at once, and its rows show it.
    (:test)
    static function resetToDefaults(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium()) {
            return true;
        }
        var view = new SettingsMenuView("Customise layout A", SettingsMenu.layoutItems(Config.LAYOUT_A));
        try {
            Properties.setValue("aUp", 3);
            Properties.setValue("aDown", 0);
            SettingsMenu.open = view;
            view.refresh();
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Fire");
            SettingsMenu.step(itemOf(view, 4).getId() as String);
            Check.equal(Properties.getValue("aUp") as Number, 0, "UP back");
            Check.equal(Properties.getValue("aDown") as Number, 3, "DOWN back");
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Turn left");
            Test.assertEqual(text(itemOf(view, 2).getSubLabel()), "Fire");
        } finally {
            SettingsMenu.open = null;
            Layouts.reset(Config.LAYOUT_A);
        }
        return true;
    }

    // Layout D's Reset to defaults, the same: UP turns right, START fires, DOWN turns left, BACK
    // kicks (#55).
    (:test)
    static function resetLayoutDToDefaults(logger as Test.Logger) as Boolean {
        if (!Edition.isPremium()) {
            return true;
        }
        var view = new SettingsMenuView("Customise layout D", SettingsMenu.layoutItems(Config.LAYOUT_D));
        try {
            Properties.setValue("dUp", 2);
            Properties.setValue("dBack", 1);
            SettingsMenu.open = view;
            view.refresh();
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Thrust");
            Test.assertEqual(itemOf(view, 4).getId() as String, "dReset");
            SettingsMenu.step(itemOf(view, 4).getId() as String);
            Check.equal(Properties.getValue("dUp") as Number, 1, "UP back");
            Check.equal(Properties.getValue("dBack") as Number, 2, "BACK back");
            Test.assertEqual(text(itemOf(view, 0).getSubLabel()), "Turn right");
            Test.assertEqual(text(itemOf(view, 1).getSubLabel()), "Fire");
            Test.assertEqual(text(itemOf(view, 2).getSubLabel()), "Turn left");
            Test.assertEqual(text(itemOf(view, 3).getSubLabel()), "Thrust");
        } finally {
            SettingsMenu.open = null;
            Layouts.reset(Config.LAYOUT_D);
        }
        return true;
    }

    // Reset best score is live in every edition, Lite too: its name, and the best score under it
    // (14, 16.3).
    (:test)
    static function resetBestIsLiveInEveryEdition(logger as Test.Logger) as Boolean {
        var game = SettingsMenu.game();
        var was = game.best;
        try {
            game.best = 12340;
            var premiums = [false, true] as Array<Boolean>;
            for (var i = 0; i < premiums.size(); i++) {
                var item = SettingsMenu.itemFor(SettingsMenu.RESET_BEST, premiums[i]);
                Test.assertEqual(item.getId() as String, SettingsMenu.RESET_BEST_ID);
                Test.assertEqual(text(item.getLabel()), "Reset best score");
                Test.assertEqual(text(item.getSubLabel()), "Best 12340");
            }
        } finally {
            game.best = was;
        }
        return true;
    }

    // Its question: no leaves the best score, yes makes the game in progress's score the best, stored
    // and in the game, and the open menu's row shows it at once, then follows the game's score.
    (:test)
    static function resetBestAsksFirst(logger as Test.Logger) as Boolean {
        var game = SettingsMenu.game();
        var was = [game.best, HighScore.load(), game.score, game.state] as Array<Number>;
        var view = new SettingsMenuView("Settings", null);
        var row = view.items().indexOf(SettingsMenu.RESET_BEST);
        try {
            game.state = Game.PLAY;
            game.best = 340;
            game.score = 25;
            HighScore.save(340);
            SettingsMenu.open = view;
            view.refresh();
            Test.assertEqual(text(itemOf(view, row).getSubLabel()), "Best 340");
            var delegate = new ResetBestDelegate();
            Test.assert(delegate.onResponse(WatchUi.CONFIRM_NO));
            Check.equal(game.best, 340, "no: the game's");
            Check.equal(HighScore.load(), 340, "no: stored");
            Test.assert(delegate.onResponse(WatchUi.CONFIRM_YES));
            Check.equal(game.best, 25, "yes: the game in progress is the best");
            Check.equal(HighScore.load(), 25, "yes: stored");
            Test.assertEqual(text(itemOf(view, row).getSubLabel()), "Best 25");
            game.score = 60;
            view.refresh();
            Test.assertEqual(text(itemOf(view, row).getSubLabel()), "Best 60");
            // From the game-over screen's menu: the best goes to 0, and the game over's score does not
            // come back as the record (#46).
            game.state = Game.OVER;
            game.best = 340;
            view.refresh();
            Test.assertEqual(text(itemOf(view, row).getSubLabel()), "Best 340");
            Test.assert(delegate.onResponse(WatchUi.CONFIRM_YES));
            Check.equal(game.best, 0, "yes with no game: 0");
            Check.equal(HighScore.load(), 0, "yes with no game: stored");
            Test.assertEqual(text(itemOf(view, row).getSubLabel()), "Best 0");
        } finally {
            SettingsMenu.open = null;
            game.best = was[0];
            game.score = was[2];
            game.state = was[3];
            HighScore.save(was[1]);
        }
        return true;
    }

    // A long UP's menu (14, 16.3, #46, #67): over a game Resume, Restart, Settings, About and Quit, the
    // development build's rows before Quit; on the title and game-over screens Settings, About and Quit.
    // About is in this menu on every screen, and in no Settings list.
    (:test)
    static function theMenuOfEachScreen(logger as Test.Logger) as Boolean {
        Test.assertEqual(PauseMenu.rows(true).toString(), [:resume, :restart, :settings, :about, :quit].toString());
        Test.assertEqual(PauseMenu.rows(false).toString(), [:settings, :about, :quit].toString());
        var screen = new PauseMenu(false);
        var labels = ["Settings", "About", "Quit"] as Array<String>;
        for (var i = 0; i < labels.size(); i++) {
            var item = screen.getItem(i) as WatchUi.MenuItem;
            Test.assertEqual(text(item.getLabel()), labels[i]);
            Test.assertEqual(item.getId() as Symbol, PauseMenu.rows(false)[i]);
        }
        Test.assert(screen.getItem(3) == null);
        Test.assertEqual(text((screen.getItem(1) as WatchUi.MenuItem).getSubLabel()), "Build information");
        var paused = new PauseMenu(true);
        Test.assertEqual((paused.getItem(0) as WatchUi.MenuItem).getId() as Symbol, :resume);
        Test.assertEqual(text((paused.getItem(2) as WatchUi.MenuItem).getLabel()), "Settings");
        var about = paused.getItem(3) as WatchUi.MenuItem;
        Test.assertEqual(about.getId() as Symbol, :about);
        Test.assertEqual(text(about.getLabel()), "About");
        Test.assertEqual(text(about.getSubLabel()), "Build information");
        var last = 4;
        while (paused.getItem(last + 1) != null) {
            last++;
        }
        Test.assertEqual((paused.getItem(last) as WatchUi.MenuItem).getId() as Symbol, :quit);
        // Settings has no About (#67): its main list, in either edition, is settings, the mode's
        // submenu and Reset best score, and the list the watch shows has no row called About.
        var editions = [false, Edition.isPremium()] as Array<Boolean>;
        for (var e = 0; e < editions.size(); e++) {
            var main = SettingsMenu.mainItems(editions[e]);
            for (var i = 0; i < main.size(); i++) {
                Test.assertMessage(main[i] >= 0 || main[i] == SettingsMenu.MODE || main[i] == SettingsMenu.RESET_BEST,
                    "a row that is no setting: " + main[i]);
            }
        }
        var settings = new SettingsMenuView("Settings", null);
        for (var i = 0; settings.getItem(i) != null; i++) {
            Test.assertMessage(!text(itemOf(settings, i).getLabel()).equals("About"), "About in Settings");
        }
        return true;
    }

    // The level and fire buttons each offer every button, and a choice the other has swaps the two,
    // so select never makes them the same and both rows show it (6.2, 16.3, #69). In Lite nothing
    // moves: the rows are locked.
    (:test)
    static function theTiltButtonsSwap(logger as Test.Logger) as Boolean {
        var level = SettingRows.indexOf("tiltLevel");
        var fire = SettingRows.indexOf("tiltFire");
        Test.assertEqual(SettingsMenu.choicesOf(level, false).toString(), [0, 1, 2, 3].toString());
        Test.assertEqual(SettingsMenu.choicesOf(fire, false).toString(), [0, 1, 2, 3].toString());
        Test.assertEqual(SettingsMenu.peersOf("tiltLevel").toString(), ["tiltFire"].toString());
        Test.assertEqual(SettingsMenu.peersOf("tiltFire").toString(), ["tiltLevel"].toString());
        Test.assertEqual(SettingsMenu.peersOf("noseUp").size(), 0);
        if (!Edition.isPremium()) {
            Check.equal(SettingsMenu.step("tiltLevel") ? 1 : 0, 0, "Lite's step");
            return true;
        }
        var was = [SettingsMenu.valueOf(level, true), SettingsMenu.valueOf(fire, true)];
        var view = new SettingsMenuView("Tilt and tap", [SettingRows.indexOf("noseUp"), level, fire] as Array<Number>);
        try {
            Properties.setValue("tiltLevel", 1);
            Properties.setValue("tiltFire", 0);
            SettingsMenu.open = view;
            view.refresh();
            var keys = ["tiltLevel", "tiltFire"] as Array<String>;
            var rows = [level, fire] as Array<Number>;
            // Each button all the way round, a step onto the other's button a swap.
            for (var k = 0; k < 2; k++) {
                var swapped = 0;
                for (var n = 0; n < 4; n++) {
                    var own = SettingsMenu.valueOf(rows[k], true);
                    var other = SettingsMenu.valueOf(rows[1 - k], true);
                    var next = (own + 1) % 4;
                    SettingsMenu.step(keys[k]);
                    Check.equal(SettingsMenu.valueOf(rows[k], true), next, keys[k] + " steps");
                    Check.equal(SettingsMenu.valueOf(rows[1 - k], true), next == other ? own : other,
                        keys[1 - k] + (next == other ? " takes the old one" : " stays"));
                    if (next == other) {
                        swapped++;
                    }
                    // Both rows show it at once.
                    for (var r = 0; r < 2; r++) {
                        Test.assertEqual(text(itemOf(view, r + 1).getSubLabel()),
                            text(SettingsMenu.subLabel(rows[r], SettingsMenu.valueOf(rows[r], true), true)));
                    }
                }
                Test.assertMessage(swapped > 0, keys[k] + " never swapped in a round");
            }
        } finally {
            SettingsMenu.open = null;
            Properties.setValue("tiltLevel", was[0]);
            Properties.setValue("tiltFire", was[1]);
            (Application.getApp() as App).onSettingsChanged();
        }
        return true;
    }

    // A build that make did not stamp shows Unknown, and fails here.
    (:test)
    static function aboutShowsTheStampedBuild(logger as Test.Logger) as Boolean {
        var lines = About.page();
        Check.equal(lines.size(), 6, "lines");
        for (var i = 0; i < lines.size(); i++) {
            Test.assert(!lines[i].equals("Unknown") && lines[i].length() > 0);
        }
        Test.assert(lines[3].length() >= 7);
        return true;
    }

    // With no property declared at all, reading one takes the app down past any catch.
    (:test)
    static function anUnknownPropertyIsItsDefault(logger as Test.Logger) as Boolean {
        Test.assertEqual(PropertyUtils.getPropertyElseDefault("settingsSchema", 0), 1);
        Test.assertEqual(PropertyUtils.getPropertyElseDefault("noSuchProperty", 42), 42);
        Check.equal(PropertyUtils.getChoice("settingsSchema", 0, 1), 0, "out of range");
        return true;
    }

    // Every screen drawn, so that an index off the end of a table fails here and not on a wrist.
    (:test)
    static function everyStateDraws(logger as Test.Logger) as Boolean {
        var size = Toybox.System.getDeviceSettings().screenWidth;
        var bitmap = Graphics.createBufferedBitmap({ :width => size, :height => size }).get() as Graphics.BufferedBitmap;
        var dc = bitmap.getDc();
        var render = new Render();
        render.layout(dc);
        var g = new Game(5);
        render.draw(dc, g);
        g.newGame();
        for (var i = 0; i < 40; i++) {
            g.h = i % g.headings.count;
            if (i % 6 == 0) {
                g.kick();
                g.fire(0.0);
            }
            g.update(0.05);
            render.draw(dc, g);
        }
        g.killShip();
        g.update(0.05);
        render.draw(dc, g);
        g.state = Game.OVER;
        render.draw(dc, g);
        return true;
    }

}
