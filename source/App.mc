import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;


class App extends Application.AppBase {

    var game as Game;
    var input as Input;
    var probe as NoProbe;

    function initialize() {
        AppBase.initialize();
        game = new Game(System.getTimer() ^ Time.now().value());
        game.best = HighScore.load();
        input = new Input(game);
        probe = Edition.probe();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new GameView(self), new GameDelegate(self)];
    }

    function onStop(state as Dictionary?) as Void {
        game.motion.run(false, game.cfg);
        game.keepBest();
        probe.onStop();
    }

    // A setting changed, on the phone or on the watch: it applies at once (design/DESIGN.md, 16.2).
    function onSettingsChanged() as Void {
        // A button held across the change may now stand for another action: let go of them all.
        input.release();
        game.configure(Edition.config());
        SettingsMenu.refresh();
        WatchUi.requestUpdate();
    }

}
