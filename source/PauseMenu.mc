import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;


// The pause menu, over the game, whose clock stops while it is covered (design/DESIGN.md, 14).
class PauseMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({ :title => Rez.Strings.Paused });
        addItem(new WatchUi.MenuItem(Rez.Strings.MenuResume, null, :resume, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.MenuRestart, null, :restart, null));
        addItem(new WatchUi.MenuItem(Rez.Strings.MenuSettings, null, :settings, null));
        (Application.getApp() as App).probe.addRows(self);
        addItem(new WatchUi.MenuItem(Rez.Strings.MenuQuit, null, :quit, null));
    }

}


class PauseMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _app as App;

    function initialize(app as App) {
        Menu2InputDelegate.initialize();
        _app = app;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :settings) {
            WatchUi.pushView(SettingsMenu.build(), new SettingsMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
            return;
        }
        if (_app.probe.onRow(item, _app.game)) {
            return;
        }
        if (id == :restart) {
            _app.game.newGame();
        }
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (id == :quit) {
            // The game's own view, the root: leaving it leaves the app.
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
    }

}
