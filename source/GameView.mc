import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;


// The game's screen and its clock: a step every 50 ms while it shows, none while the menu covers
// it (design/DESIGN.md, 4.2).
class GameView extends WatchUi.View {

    static const INTERVAL = 50;
    // Milliseconds between calls that keep the backlight on.
    static const LIGHT = 1000;

    private var _app as App;
    private var _render as Render;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _last as Number = 0;
    private var _litAt as Number = 0;
    private var _mayLight as Boolean = true;
    // The first frame after the view shows again, whose interval the waves' cap leaves out (8.4).
    private var _shown as Boolean = true;

    function initialize(app as App) {
        View.initialize();
        _app = app;
        _render = new Render();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        _render.layout(dc);
    }

    function onShow() as Void {
        _last = System.getTimer();
        _litAt = _last - LIGHT;
        _mayLight = true;
        _shown = true;
        Touch.retry();
        _timer.start(method(:onTick), INTERVAL, true);
    }

    function onHide() as Void {
        _timer.stop();
        _app.input.release();
        _app.game.motion.run(false, _app.game.cfg);
    }

    function onTick() as Void {
        var now = System.getTimer();
        var interval = now - _last;
        _last = now;
        var game = _app.game;
        var on = game.playing();
        game.motion.run(on, game.cfg);
        Touch.set(!on || game.cfg.tilt);
        if (on && _mayLight && now - _litAt >= LIGHT) {
            _litAt = now;
            _mayLight = Feedback.light();
        }
        if (!_shown) {
            game.timed(interval);
        }
        _shown = false;
        var dt = interval / 1000.0;
        game.update(dt < Physics.DT_CLAMP ? dt : Physics.DT_CLAMP);
        _app.probe.onFrame(interval, System.getTimer() - now);
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var from = System.getTimer();
        _render.draw(dc, _app.game);
        _app.probe.onDrawn(dc, _app.game, System.getTimer() - from);
    }

}
