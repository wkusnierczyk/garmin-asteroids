import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;


// The settings on the watch (design/DESIGN.md, 16.3): one row per setting with its value under
// its name, and About last. Select steps a live row to its next value. In Lite every row is
// locked: it shows Premium's default, marked, and select does nothing. Every row is a plain
// MenuItem, the one kind the watches draw as it should be (the playbook's settings reference).
module SettingsMenu {

    // The open menu, so that a change made elsewhere shows at once.
    var open as SettingsMenuView? = null;

    // The setting step() last set out to write. A test reads it: in Lite the properties are not
    // declared, so a write of one would fail by itself and hide a broken lock.
    var tried as String? = null;

    function build() as SettingsMenuView {
        return new SettingsMenuView();
    }

    function refresh() as Void {
        var menu = open;
        if (menu != null) {
            menu.refresh();
        }
    }

    // A setting's value now: the stored one, or in Lite the default it shows.
    function valueOf(row as Number, premium as Boolean) as Number {
        var fallback = SettingRows.DEFAULTS[row];
        return premium
            ? PropertyUtils.getChoice(SettingRows.KEYS[row], fallback, SettingRows.valuesOf(row).size())
            : fallback;
    }

    // The text under a row's name, for a value of the setting.
    function subLabel(row as Number, value as Number, premium as Boolean) as String {
        var text = Application.loadResource(SettingRows.valuesOf(row)[value]) as String;
        return premium
            ? text
            : Lang.format(Application.loadResource(Rez.Strings.LockedValue) as String, [text]);
    }

    function rowFor(row as Number, value as Number, premium as Boolean) as WatchUi.MenuItem {
        return new WatchUi.MenuItem(SettingRows.nameOf(row), subLabel(row, value, premium), SettingRows.KEYS[row], null);
    }

    // Whether the watch has what a setting needs.
    function offered(key as String) as Boolean {
        return !(key.equals("steer") || key.equals("shake")) || Edition.hasAccelerometer();
    }

    // Select on a setting's row: its next value, stored and applied. A locked row writes nothing.
    function step(key as String) as Boolean {
        var premium = Edition.isPremium();
        var row = SettingRows.indexOf(key);
        if (!premium || row < 0) {
            return false;
        }
        tried = key;
        var next = (valueOf(row, premium) + 1) % SettingRows.valuesOf(row).size();
        try {
            Properties.setValue(key, next);
        } catch (e) {
            return false;
        }
        // The system calls this for a change from the phone, not for one made here.
        (Application.getApp() as App).onSettingsChanged();
        return true;
    }

}


class SettingsMenuView extends WatchUi.Menu2 {

    // The row of each item, About's left out.
    private var _rows as Array<Number> = [] as Array<Number>;

    function initialize() {
        Menu2.initialize({ :title => Rez.Strings.MenuSettings });
        var premium = Edition.isPremium();
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            if (SettingsMenu.offered(SettingRows.KEYS[row])) {
                _rows.add(row);
                addItem(SettingsMenu.rowFor(row, SettingsMenu.valueOf(row, premium), premium));
            }
        }
        addItem(new WatchUi.MenuItem(Rez.Strings.AboutTitle, Rez.Strings.AboutSubLabel, About.ID, null));
    }

    function refresh() as Void {
        var premium = Edition.isPremium();
        for (var i = 0; i < _rows.size(); i++) {
            var item = getItem(i);
            if (item != null) {
                item.setSubLabel(SettingsMenu.subLabel(_rows[i], SettingsMenu.valueOf(_rows[i], premium), premium));
            }
        }
    }

    function onShow() as Void {
        Menu2.onShow();
        SettingsMenu.open = self;
        refresh();
    }

    function onHide() as Void {
        Menu2.onHide();
        SettingsMenu.open = null;
    }

}


class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId() as String;
        if (id.equals(About.ID)) {
            WatchUi.pushView(new AboutView(), new AboutDelegate(), WatchUi.SLIDE_IMMEDIATE);
            return;
        }
        SettingsMenu.step(id);
    }

}
