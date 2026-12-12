import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;


// The firmware's events, passed on to Input. Raw keys, not the behaviours built on them: on a
// touch watch a swipe is also onBack and a tap onSelect, so a stray swipe would fire or turn
// (design/DESIGN.md, 6.1).
class GameDelegate extends WatchUi.BehaviorDelegate {

    private var _app as App;

    function initialize(app as App) {
        BehaviorDelegate.initialize();
        _app = app;
    }

    function onKeyPressed(event as WatchUi.KeyEvent) as Boolean {
        _app.probe.onInput("press", event.getKey());
        return _app.input.pressed(event.getKey(), System.getTimer());
    }

    function onKeyReleased(event as WatchUi.KeyEvent) as Boolean {
        _app.probe.onInput("release", event.getKey());
        return _app.input.released(event.getKey(), System.getTimer());
    }

    function onKey(event as WatchUi.KeyEvent) as Boolean {
        _app.probe.onInput("key", event.getKey());
        return _app.input.key(event.getKey());
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        _app.probe.onInput("tap", -1);
        return _app.input.tap();
    }

    function onMenu() as Boolean {
        _app.probe.onInput("menu", -1);
        if (_app.input.menu()) {
            // Before the menu takes the screen: in the view's onHide the watch refuses (#24).
            Touch.set(true);
            WatchUi.pushView(new PauseMenu(_app.game.playing()), new PauseMenuDelegate(_app), WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }

    function onBack() as Boolean {
        _app.probe.onInput("back", -1);
        return _app.input.back();
    }

}
