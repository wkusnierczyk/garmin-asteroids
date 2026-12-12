import Toybox.Application;
import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.WatchUi;


// The settings on the watch (design/DESIGN.md, 16.3): one row per setting with its value under
// its name, the controls in submenus, then Reset best score. Select steps a live row to its
// next value. In Lite every setting's row is locked: it shows Premium's default, marked, and select
// does nothing; Reset best score is live in every edition. Every row is a plain MenuItem, the one
// kind the watches draw as it should be (the playbook's settings reference).
//
//   Control mode
//   Buttons ▸ (in buttons mode) or Tilt and tap ▸ (in tilt and tap mode), in the same place
//     Buttons: Button layout, Customise layout <current> ▸ (UP, START, DOWN, BACK, Reset to defaults);
//       a button's choice swaps with the button that had it, so each action is on one button
//     Tilt and tap: Nose up, Level button, Fire button; each button's choice swaps with the other's
//       when it is that one's, so the two are never the same button
//   the other settings, Reset best score
//
// A row that cannot act is hidden, and comes back in its place when it can (#56): the four assists,
// Auto-shield among them (#70), with Auto mode off, Shield recharge and Shield bounce with no shield,
// Shield recharge with a permanent one too, Thrust and Kick fires in tilt and tap mode. Each follows the row that governs it, so nothing above
// that row moves.
module SettingsMenu {

    // A menu's items, each a setting's row or one of these, which are no setting.
    // The control mode's submenu: Buttons, or Tilt and tap.
    const MODE = -1;
    // Customise layout <current>.
    const CUSTOMISE = -2;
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

    // The main list, which follows the settings: its rows come and go as they change.
    function build() as SettingsMenuView {
        return new SettingsMenuView(Rez.Strings.MenuSettings, null);
    }

    function refresh() as Void {
        var menu = open;
        if (menu != null) {
            menu.refresh();
        }
    }

    // A setting's value now: the stored one, or in Lite the one it shows.
    function valueOf(row as Number, premium as Boolean) as Number {
        return premium
            ? PropertyUtils.getChoice(SettingRows.KEYS[row], SettingRows.DEFAULTS[row], SettingRows.valuesOf(row).size())
            : liteValueOf(row);
    }

    // What Lite shows, Premium's default but in one row (16.3, #56, #70): Auto mode on, Premium's
    // default, so that the four assists show below it as a teaser, each off; Auto-shield is the one
    // whose default is not, off as Lite plays, so that its recharge and bounce are hidden.
    function liteValueOf(row as Number) as Number {
        if (SettingRows.KEYS[row].equals("shield")) {
            return 0;
        }
        return SettingRows.DEFAULTS[row];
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

    // The main list: Control mode, the mode's submenu, the other settings that show, Reset best
    // score. About is not here but in the long UP's menu (PauseMenu, #67).
    function mainItems(premium as Boolean) as Array<Number> {
        var items = [] as Array<Number>;
        for (var row = 0; row < SettingRows.KEYS.size(); row++) {
            var key = SettingRows.KEYS[row];
            if (!inSubmenu(key) && shown(key, premium)) {
                items.add(row);
            }
            if (key.equals("steer")) {
                items.add(MODE);
            }
        }
        items.add(RESET_BEST);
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

    // Whether a setting's row shows: the watch has what it needs, and it can act as the settings
    // stand (#56). The assists, Auto-shield among them (#70), act only with Auto mode on, bounce only
    // with a shield, which needs both, recharge only with a timed one, 1 s or 2 s, and in tilt and tap
    // mode the ship thrusts by pitch, so Thrust and Kick fires do nothing.
    function shown(key as String, premium as Boolean) as Boolean {
        if (!offered(key)) {
            return false;
        }
        var auto = valueOfKey("autoMode", premium) == 1;
        if (key.equals("autoShoot") || key.equals("autoRotate") || key.equals("autoThrust") || key.equals("shield")) {
            return auto;
        }
        if (key.equals("recharge")) {
            var shield = valueOfKey("shield", premium);
            return auto && (shield == 1 || shield == 2);
        }
        if (key.equals("bounce")) {
            return auto && valueOfKey("shield", premium) != 0;
        }
        if (key.equals("thrust") || key.equals("kickTiming")) {
            return !tiltMode(premium);
        }
        return true;
    }

    // The values select steps through: all of a setting's. The level and fire buttons offer every
    // button too, and a choice the other has swaps the two (#69).
    function choicesOf(row as Number, premium as Boolean) as Array<Number> {
        var choices = [] as Array<Number>;
        for (var v = 0; v < SettingRows.valuesOf(row).size(); v++) {
            choices.add(v);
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

    // The settings that never share a value with a setting: a layout's other buttons, each action
    // on one of them (6.2, #65), and tilt and tap mode's other button, the level and fire buttons
    // never the same one (#69). None for any other setting.
    function peersOf(key as String) as Array<String> {
        if (key.equals("tiltLevel")) {
            return ["tiltFire"] as Array<String>;
        }
        if (key.equals("tiltFire")) {
            return ["tiltLevel"] as Array<String>;
        }
        var peers = [] as Array<String>;
        if (inLayout(key) && Layouts.BUTTONS.indexOf(key.substring(1, null) as String) >= 0) {
            var prefix = key.substring(0, 1) as String;
            for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                var other = prefix + Layouts.BUTTONS[b];
                if (!other.equals(key)) {
                    peers.add(other);
                }
            }
        }
        return peers;
    }

    // A setting about to take a value: the peer that has the value takes this one's, so that a
    // layout keeps each action on one button and the level and fire buttons stay apart (6.2, #65,
    // #69).
    function swap(key as String, next as Number, premium as Boolean) as Void {
        var peers = peersOf(key);
        for (var p = 0; p < peers.size(); p++) {
            if (valueOfKey(peers[p], premium) == next) {
                Properties.setValue(peers[p], valueOfKey(key, premium));
                return;
            }
        }
    }

    // Select on a setting's row: its next value, stored and applied; on a layout's button or the
    // level or fire button, the peer that had the value takes its old one; on a layout's reset, its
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
                var next = nextOf(row, premium);
                swap(key, next, premium);
                Properties.setValue(key, next);
            } catch (e) {
                return false;
            }
        }
        // The system calls this for a change from the phone, not for one made here.
        (Application.getApp() as App).onSettingsChanged();
        // Rows below this one may have come or gone: the focus stays on it.
        var menu = open;
        if (menu != null) {
            menu.keepFocus(key);
        }
        return true;
    }

}


class SettingsMenuView extends WatchUi.Menu2 {

    // What each item is, in order: a setting's row, or SettingsMenu's code of an item that is none.
    private var _items as Array<Number> = [] as Array<Number>;
    // The main list, whose rows follow the settings, rather than a submenu's fixed ones.
    private var _main as Boolean = false;
    // Rows came or went since select last kept the focus.
    private var _moved as Boolean = false;
    // The row this view last put the focus on, or -1. Menu2 has no getFocus: a test reads this.
    private var _focus as Number = -1;

    // A submenu with the items given, or with none given the main list.
    function initialize(title as String or ResourceId, items as Array<Number>?) {
        Menu2.initialize({ :title => title });
        var premium = Edition.isPremium();
        _main = items == null;
        show(items == null ? SettingsMenu.mainItems(premium) : items as Array<Number>, premium);
        _moved = false;
    }

    // The row this view last put the focus on, or -1 if none.
    function focused() as Number {
        return _focus;
    }

    // The focus on a row, which the view remembers.
    function focusOn(at as Number) as Void {
        _focus = at;
        setFocus(at);
    }

    // What each item is, in order.
    function items() as Array<Number> {
        return _items;
    }

    // The rows made the items given. Menu2 has no insert: from the first item that differs, each row
    // is made again in its place, and the list grows or shrinks at its end. A row that comes or goes
    // follows the one that governs it, so the rows above that one stay as they are. The first index
    // that differs, or -1 if none does.
    private function show(items as Array<Number>, premium as Boolean) as Number {
        var from = 0;
        while (from < _items.size() && from < items.size() && _items[from] == items[from]) {
            from++;
        }
        if (from == _items.size() && from == items.size()) {
            return -1;
        }
        for (var i = from; i < items.size(); i++) {
            var item = SettingsMenu.itemFor(items[i], premium);
            if (i < _items.size()) {
                updateItem(item, i);
            } else {
                addItem(item);
            }
        }
        for (var i = _items.size() - 1; i >= items.size(); i--) {
            deleteItem(i);
        }
        _items = items;
        _moved = true;
        return from;
    }

    // The focus on the row select stepped, once rows have come or gone: refresh() put it on the row
    // before the first that changed, which in buttons and tilt and tap mode is the mode's submenu,
    // not Control mode.
    function keepFocus(key as String) as Void {
        if (_moved) {
            _moved = false;
            var at = findItemById(key);
            if (at >= 0) {
                focusOn(at);
            }
        }
    }

    // The rows that show, the values under them, and the names that follow a setting: the mode's
    // submenu follows Control mode, Customise layout follows Button layout; and the best score under
    // its reset.
    function refresh() as Void {
        var premium = Edition.isPremium();
        if (_main) {
            // Menu2 keeps its focus's index, which after rows came or went may be another row or
            // past the end (a change from the phone). The focus goes to the row before the first
            // that changed: the one that governs it.
            var from = show(SettingsMenu.mainItems(premium), premium);
            if (from >= 0) {
                var at = from - 1;
                if (at > _items.size() - 1) {
                    at = _items.size() - 1;
                }
                focusOn(at < 0 ? 0 : at);
            }
        }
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
        if (id.equals(SettingsMenu.MODE_ID)) {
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
