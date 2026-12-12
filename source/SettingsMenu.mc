import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;


// The settings on the watch (design/DESIGN.md, 16.3): one row per setting with its value under
// its name, the controls in submenus, then Reset best score and About. Select steps a live row to its
// next value. In Lite every setting's row is locked: it shows Premium's default, marked, and select
// does nothing; Reset best score is live in every edition. Every row is a plain MenuItem, the one
// kind the watches draw as it should be (the playbook's settings reference).
//
//   Control mode
//   Buttons ▸ (in buttons mode) or Tilt and tap ▸ (in tilt and tap mode), in the same place
//     Buttons: Button layout, Customise layout <current> ▸ (UP, START, DOWN, BACK, Reset to defaults)
//     Tilt and tap: Nose up, Level button, Fire button
//   the other settings, Reset best score, About
module SettingsMenu {

    // A menu's items, each a setting's row or one of these, which are no setting.
    // The control mode's submenu: Buttons, or Tilt and tap.
    const MODE = -1;
    // Customise layout <current>.
    const CUSTOMISE = -2;
    const ABOUT = -3;
    // Reset best score: an action, live in every edition (14).
    const RESET_BEST = -4;
    // Reset to defaults, of layout RESET - item: A's is RESET, B's RESET - 1, C's RESET - 2, D's RESET - 3.
    const RESET = -10;

    // The ids of the submenus' rows and of Reset best score.
    const MODE_ID = "controls";
    const CUSTOMISE_ID = "customise";
    const RESET_BEST_ID = "resetBest";

    // The open menu, so that a change made elsewhere shows at once.
    var open as SettingsMenuView? = null;

    // The setting step() last set out to write. A test reads it: in Lite the properties are not
    // declared, so a write of one would fail by itself and hide a broken lock.
    var tried as String? = null;

    function build() as SettingsMenuView {
        return new SettingsMenuView(Rez.Strings.MenuSettings, mainItems());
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

    function valueOfKey(key as String, premium as Boolean) as Number {
        return valueOf(SettingRows.indexOf(key), premium);
    }

    // Whether the control mode is tilt and tap; never on a watch without the accelerometer.
    function tiltMode(premium as Boolean) as Boolean {
        return offered("steer") && valueOfKey("steer", premium) == 1;
    }

    // The text under a row's name, for a value of the setting.
    function subLabel(row as Number, value as Number, premium as Boolean) as String {
        var text = Application.loadResource(SettingRows.valuesOf(row)[value]) as String;
        return premium
            ? text
            : Lang.format(Application.loadResource(Rez.Strings.LockedValue) as String, [text]);
    }

    // A row's name on the watch: in a submenu, short, since the submenu says whose it is; elsewhere
    // the phone's.
    function nameOf(row as Number) as String or ResourceId {
        var key = SettingRows.KEYS[row];
        if (key.equals("noseUp")) {
            return Rez.Strings.MenuNoseUp;
        }
        if (key.equals("tiltLevel")) {
            return Rez.Strings.MenuLevelButton;
        }
        if (key.equals("tiltFire")) {
            return Rez.Strings.MenuFireButton;
        }
        var button = inLayout(key) ? Layouts.BUTTONS.indexOf(key.substring(1, null) as String) : -1;
        if (button >= 0) {
            return SettingRows.valuesOf(SettingRows.indexOf("tiltLevel"))[button];
        }
        return SettingRows.nameOf(row);
    }

    function rowFor(row as Number, value as Number, premium as Boolean) as WatchUi.MenuItem {
        return new WatchUi.MenuItem(nameOf(row), subLabel(row, value, premium), SettingRows.KEYS[row], null);
    }

    // The name of an item that is no setting.
    function labelOf(item as Number, premium as Boolean) as String or ResourceId {
        if (item == MODE) {
            return tiltMode(premium) ? Rez.Strings.SteerTiltAndTap : Rez.Strings.SteerButtons;
        }
        if (item == CUSTOMISE) {
            return Lang.format(Application.loadResource(Rez.Strings.MenuCustomise) as String,
                [Layouts.PREFIXES[valueOfKey("layout", premium)].toUpper()]);
        }
        if (item == ABOUT) {
            return Rez.Strings.AboutTitle;
        }
        if (item == RESET_BEST) {
            return Rez.Strings.MenuResetBest;
        }
        return Rez.Strings.MenuResetDefaults;
    }

    // The item of a setting's row or of one that is no setting.
    function itemFor(item as Number, premium as Boolean) as WatchUi.MenuItem {
        if (item >= 0) {
            return rowFor(item, valueOf(item, premium), premium);
        }
        if (item == MODE) {
            return new WatchUi.MenuItem(labelOf(item, premium), null, MODE_ID, null);
        }
        if (item == CUSTOMISE) {
            return new WatchUi.MenuItem(labelOf(item, premium), null, CUSTOMISE_ID, null);
        }
        if (item == ABOUT) {
            return new WatchUi.MenuItem(Rez.Strings.AboutTitle, Rez.Strings.AboutSubLabel, About.ID, null);
        }
        if (item == RESET_BEST) {
            return new WatchUi.MenuItem(labelOf(item, premium), bestLabel(), RESET_BEST_ID, null);
        }
        // Reset to defaults: an action, which Lite shows locked.
        return new WatchUi.MenuItem(labelOf(item, premium), premium ? null : Rez.Strings.LockedAction,
            Layouts.PREFIXES[RESET - item] + "Reset", null);
    }

    // The app's game, which holds the best score.
    function game() as Game {
        return (Application.getApp() as App).game;
    }

    // Reset best score's sub-label: the best score it would reset, the game in progress's score once
    // it beats the stored one (the stored one with no game in progress), in the game-over screen's
    // words.
    function bestLabel() as String {
        return Lang.format(Application.loadResource(Rez.Strings.BestScore) as String, [game().record()]);
    }

    // The best score over all games from the game in progress, or from 0 with none, stored and in the
    // game, and the open menu shows it.
    function resetBest() as Void {
        game().resetBest();
        refresh();
    }

    // Whether a key is one of a layout's buttons or its reset (6.2).
    function inLayout(key as String) as Boolean {
        if (key.length() < 3 || Layouts.PREFIXES.indexOf(key.substring(0, 1) as String) < 0) {
            return false;
        }
        var rest = key.substring(1, null) as String;
        return Layouts.BUTTONS.indexOf(rest) >= 0 || rest.equals("Reset");
    }

    // Whether a setting's row is in one of the controls' submenus rather than the main list. The
    // layouts' resets are in none: the watch has Reset to defaults instead, the phone the rows.
    function inSubmenu(key as String) as Boolean {
        return key.equals("layout") || key.equals("noseUp") || key.equals("tiltLevel") || key.equals("tiltFire")
            || inLayout(key);
    }

    // The main list: Control mode, the mode's submenu, the other settings, Reset best score, About.
    function mainItems() as Array<Number> {
        var items = [] as Array<Number>;
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            var key = SettingRows.KEYS[row];
            if (!inSubmenu(key) && offered(key)) {
                items.add(row);
            }
            if (key.equals("steer")) {
                items.add(MODE);
            }
        }
        items.add(RESET_BEST);
        items.add(ABOUT);
        return items;
    }

    // The control mode's submenu: in buttons mode the layout and its customising, in tilt and tap
    // mode what nose up does and the level and fire buttons.
    function modeItems(premium as Boolean) as Array<Number> {
        if (tiltMode(premium)) {
            return [SettingRows.indexOf("noseUp"), SettingRows.indexOf("tiltLevel"), SettingRows.indexOf("tiltFire")]
                as Array<Number>;
        }
        return [SettingRows.indexOf("layout"), CUSTOMISE] as Array<Number>;
    }

    // A layout's submenu: its four buttons, then Reset to defaults.
    function layoutItems(layout as Number) as Array<Number> {
        var prefix = Layouts.PREFIXES[layout];
        var items = [] as Array<Number>;
        for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
            items.add(SettingRows.indexOf(prefix + Layouts.BUTTONS[b]));
        }
        items.add(RESET - layout);
        return items;
    }

    // Whether the watch has what a setting needs.
    function offered(key as String) as Boolean {
        return !(key.equals("steer") || key.equals("shake")) || Edition.hasAccelerometer();
    }

    // The values select steps through: all of a setting's, but the level button's leave out the
    // fire button's and the other way round, so the two are never the same (#37).
    function choicesOf(row as Number, premium as Boolean) as Array<Number> {
        var key = SettingRows.KEYS[row];
        var taken = -1;
        if (key.equals("tiltLevel")) {
            taken = valueOfKey("tiltFire", premium);
        } else if (key.equals("tiltFire")) {
            taken = valueOfKey("tiltLevel", premium);
        }
        var choices = [] as Array<Number>;
        for (var v = 0; v < SettingRows.valuesOf(row).size(); v++) {
            if (v != taken) {
                choices.add(v);
            }
        }
        return choices;
    }

    // The value after a setting's current one, among its choices.
    function nextOf(row as Number, premium as Boolean) as Number {
        var choices = choicesOf(row, premium);
        var now = valueOf(row, premium);
        for (var i = 0; i < choices.size(); i++) {
            if (choices[i] > now) {
                return choices[i];
            }
        }
        return choices[0];
    }

    // Select on a setting's row: its next value, stored and applied; on a layout's reset, its
    // default buttons. A locked row writes nothing.
    function step(key as String) as Boolean {
        var premium = Edition.isPremium();
        var row = SettingRows.indexOf(key);
        if (!premium || row < 0) {
            return false;
        }
        tried = key;
        if (inLayout(key) && (key.substring(1, null) as String).equals("Reset")) {
            // Reset acts at once: the layout's buttons back to their defaults, and itself to keep.
            Layouts.reset(Layouts.PREFIXES.indexOf(key.substring(0, 1) as String));
        } else {
            try {
                Properties.setValue(key, nextOf(row, premium));
            } catch (e) {
                return false;
            }
        }
        // The system calls this for a change from the phone, not for one made here.
        (Application.getApp() as App).onSettingsChanged();
        return true;
    }

}


class SettingsMenuView extends WatchUi.Menu2 {

    // What each item is, in order: a setting's row, or SettingsMenu's code of an item that is none.
    private var _items as Array<Number> = [] as Array<Number>;

    function initialize(title as String or ResourceId, items as Array<Number>) {
        Menu2.initialize({ :title => title });
        _items = items;
        var premium = Edition.isPremium();
        for (var i = 0; i < items.size(); i++) {
            addItem(SettingsMenu.itemFor(items[i], premium));
        }
    }

    // The values under the rows, and the names that follow a setting: the mode's submenu follows
    // Control mode, Customise layout follows Button layout; and the best score under its reset.
    function refresh() as Void {
        var premium = Edition.isPremium();
        for (var i = 0; i < _items.size(); i++) {
            var item = getItem(i);
            var code = _items[i];
            if (item != null && code >= 0) {
                item.setSubLabel(SettingsMenu.subLabel(code, SettingsMenu.valueOf(code, premium), premium));
            } else if (item != null && (code == SettingsMenu.MODE || code == SettingsMenu.CUSTOMISE)) {
                item.setLabel(SettingsMenu.labelOf(code, premium));
            } else if (item != null && code == SettingsMenu.RESET_BEST) {
                item.setSubLabel(SettingsMenu.bestLabel());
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
        var premium = Edition.isPremium();
        if (id.equals(About.ID)) {
            WatchUi.pushView(new AboutView(), new AboutDelegate(), WatchUi.SLIDE_IMMEDIATE);
        } else if (id.equals(SettingsMenu.MODE_ID)) {
            push(item, SettingsMenu.modeItems(premium));
        } else if (id.equals(SettingsMenu.CUSTOMISE_ID)) {
            push(item, SettingsMenu.layoutItems(SettingsMenu.valueOfKey("layout", premium)));
        } else if (id.equals(SettingsMenu.RESET_BEST_ID)) {
            WatchUi.pushView(new WatchUi.Confirmation(Application.loadResource(Rez.Strings.ResetBestConfirm) as String),
                new ResetBestDelegate(), WatchUi.SLIDE_IMMEDIATE);
        } else {
            SettingsMenu.step(id);
        }
    }

    private function push(item as WatchUi.MenuItem, items as Array<Number>) as Void {
        WatchUi.pushView(new SettingsMenuView(item.getLabel(), items), new SettingsMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
    }

}


// Reset best score's question: yes resets it, no leaves it. The confirmation goes by itself.
class ResetBestDelegate extends WatchUi.ConfirmationDelegate {

    function initialize() {
        ConfirmationDelegate.initialize();
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            SettingsMenu.resetBest();
        }
        return true;
    }

}
