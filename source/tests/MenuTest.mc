import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;


(:test)
class MenuTest {

    // Rows are made from (row, value, premium), so any build can check both editions' (16.3).
    (:test)
    static function litesRowsShowPremiumsDefaultsLocked(logger as Test.Logger) as Boolean {
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            var value = SettingRows.DEFAULTS[row];
            Check.equal(SettingsMenu.valueOf(row, false), value, SettingRows.KEYS[row]);
            var plain = SettingsMenu.subLabel(row, value, true);
            Test.assertEqual(SettingsMenu.subLabel(row, value, false), plain + " · Premium");
        }
        return true;
    }

    // Select on a locked row sets out to write nothing. In Lite a write would fail by itself,
    // the property being undeclared, so it is the attempt that is watched.
    (:test)
    static function selectWritesOnlyLiveRows(logger as Test.Logger) as Boolean {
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
    // Reset best score and About; Buttons holds the layout and Customise layout <current>, which holds the four buttons and
    // Reset to defaults; the layouts' resets are the phone's alone. Lite shows the same, locked.
    (:test)
    static function theMenusTree(logger as Test.Logger) as Boolean {
        var premium = Edition.isPremium();
        var main = SettingsMenu.mainItems();
        var at = Edition.hasAccelerometer() ? 1 : 0;
        if (at == 1) {
            Check.equal(main[0], SettingRows.indexOf("steer"), "Control mode first");
        }
        Check.equal(main[at], SettingsMenu.MODE, "the mode's submenu next");
        Check.equal(main[at + 1], SettingRows.indexOf("thrust"), "then the rest");
        Check.equal(main[main.size() - 2], SettingsMenu.RESET_BEST, "Reset best score before it");
        Check.equal(main[main.size() - 1], SettingsMenu.ABOUT, "About last");
        for (var i = 0; i < main.size(); i++) {
            if (main[i] >= 0) {
                Test.assertMessage(!SettingsMenu.inSubmenu(SettingRows.KEYS[main[i]]), SettingRows.KEYS[main[i]]);
            }
        }
        // Each layout's buttons and reset, the layout, nose up and the tilt buttons are in submenus or
        // the phone's.
        Check.equal(main.size(), SettingRows.KEYS.size() - 24 + 3 - (1 - at) * 2, "every other row");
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
        var view = new SettingsMenuView("Settings", SettingsMenu.mainItems());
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
            Properties.setValue("dBack", 0);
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
        var main = SettingsMenu.mainItems();
        var view = new SettingsMenuView("Settings", main);
        var row = main.indexOf(SettingsMenu.RESET_BEST);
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

    // A long UP's menu (14, 16.3, #46): over a game Resume, Restart, Settings and Quit, the development
    // build's rows before Quit; on the title and game-over screens Settings, About and Quit.
    (:test)
    static function theMenuOfEachScreen(logger as Test.Logger) as Boolean {
        Test.assertEqual(PauseMenu.rows(true).toString(), [:resume, :restart, :settings, :quit].toString());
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
        var last = 3;
        while (paused.getItem(last + 1) != null) {
            last++;
        }
        Test.assertEqual((paused.getItem(last) as WatchUi.MenuItem).getId() as Symbol, :quit);
        Test.assert(paused.findItemById(:about) < 0);
        return true;
    }

    // The level button's choices leave out the fire button's, and the other way round, so select
    // never makes them the same (#37).
    (:test)
    static function theTiltButtonsAreNeverTheSame(logger as Test.Logger) as Boolean {
        var level = SettingRows.indexOf("tiltLevel");
        var fire = SettingRows.indexOf("tiltFire");
        Test.assertEqual(SettingsMenu.choicesOf(level, false).toString(), [0, 1, 3].toString());
        Test.assertEqual(SettingsMenu.choicesOf(fire, false).toString(), [0, 2, 3].toString());
        if (!Edition.isPremium()) {
            return true;
        }
        var was = [SettingsMenu.valueOf(level, true), SettingsMenu.valueOf(fire, true)];
        try {
            Properties.setValue("tiltLevel", 1);
            Properties.setValue("tiltFire", 0);
            Test.assertEqual(SettingsMenu.choicesOf(level, true).toString(), [1, 2, 3].toString());
            var seen = [] as Array<Number>;
            for (var i = 0; i < 3; i++) {
                SettingsMenu.step("tiltLevel");
                seen.add(SettingsMenu.valueOf(level, true));
            }
            Test.assertEqual(seen.toString(), [2, 3, 1].toString());
            seen = [] as Array<Number>;
            for (var i = 0; i < 3; i++) {
                SettingsMenu.step("tiltFire");
                seen.add(SettingsMenu.valueOf(fire, true));
            }
            Test.assertEqual(seen.toString(), [2, 3, 0].toString());
        } finally {
            Properties.setValue("tiltLevel", was[0]);
            Properties.setValue("tiltFire", was[1]);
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
