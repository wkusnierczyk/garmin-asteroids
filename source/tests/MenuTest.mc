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
            SettingsMenu.step(SettingRows.KEYS[row]);
            Test.assertEqual(SettingsMenu.tried != null, Edition.isPremium());
            // All the way round, so that the test leaves the settings as they were.
            if (Edition.isPremium()) {
                for (var i = 1; i < SettingRows.valuesOf(row).size(); i++) {
                    SettingsMenu.step(SettingRows.KEYS[row]);
                }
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
