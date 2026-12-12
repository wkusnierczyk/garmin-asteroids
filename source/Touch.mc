import Toybox.Lang;
import Toybox.WatchUi;


// The touch screen: off while a game is played, unless tilt steering fires by a tap
// (design/DESIGN.md, 6.6). Switched only while the game has the screen: from its frames, and on a
// long UP before the pause menu opens. Never from the view's onHide, where the watch throws (#24).
// A watch that refuses is left as it is, and the game goes on.
module Touch {

    // As last set here; the system's is on when the app starts.
    var on as Boolean = true;
    // False once the watch has refused: nothing more is asked of it.
    var works as Boolean = true;

    function set(want as Boolean) as Void {
        if (want == on || !works || !(WatchUi has :configureTouchEvents)) {
            return;
        }
        try {
            WatchUi.configureTouchEvents({:enabled => want} as WatchUi.TouchEventSettings);
            on = want;
        } catch (e) {
            works = false;
        }
    }

}
