import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;


// The menu a long UP opens, on every screen (design/DESIGN.md, 14). Over a game it is the pause menu,
// whose clock stops while it is covered. On the title and game-over screens, where START starts a game,
// it has no game to resume or restart: it is there for Settings and About. About is in this menu
// alone, not in Settings, being no setting (#67).
class PauseMenu extends WatchUi.Menu2 {

    // Its rows, in order. The development build's own rows go before Quit, in play.
    static function rows(playing as Boolean) as Array<Symbol> {
        return playing
            ? [:resume, :restart, :settings, :about, :quit] as Array<Symbol>
            : [:settings, :about, :quit] as Array<Symbol>;
    }

    static function itemOf(id as Symbol) as WatchUi.MenuItem {
        if (id == :about) {
            return new WatchUi.MenuItem(Rez.Strings.AboutTitle, Rez.Strings.AboutSubLabel, id, null);
        }
        var label = id == :resume ? Rez.Strings.MenuResume
            : id == :restart ? Rez.Strings.MenuRestart
            : id == :settings ? Rez.Strings.MenuSettings : Rez.Strings.MenuQuit;
        return new WatchUi.MenuItem(label, null, id, null);
    }

    function initialize(playing as Boolean) {
        Menu2.initialize({ :title => playing ? Rez.Strings.Paused : Rez.Strings.AppName });
        var ids = PauseMenu.rows(playing);
        for (var i = 0; i < ids.size(); i++) {
            if (playing && ids[i] == :quit) {
                (Application.getApp() as App).probe.addRows(self);
            }
            addItem(PauseMenu.itemOf(ids[i]));
        }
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
        if (id == :about) {
            WatchUi.pushView(new AboutView(), new AboutDelegate(), WatchUi.SLIDE_IMMEDIATE);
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
