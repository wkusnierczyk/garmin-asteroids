import Toybox.Lang;
import Toybox.WatchUi;


// The touch screen: off while a game is played, unless tilt steering fires by a tap
// (design/DESIGN.md, 6.6). Switched only while the game has the screen: from its frames, and on a
// long UP before the pause menu opens. Never from the view's onHide, where the watch throws (#24);
// make check-touch holds the code to that. The game only ever turns touch off and back to what the
// player had: never on against a player who turned it off.
module Touch {

    // What the player had when the game first switched it; read then.
    var start as Boolean? = null;
    // As last set here, and taken by the watch.
    var on as Boolean = true;
    // False after the watch threw, until the game's view shows again and retry() is called.
    var works as Boolean = true;

    function set(want as Boolean) as Void {
        if (!works || !(WatchUi has :configureTouchEvents)) {
            return;
        }
        if (start == null) {
            start = true;
            if (WatchUi has :getTouchEventsConfiguration) {
                try {
                    start = WatchUi.getTouchEventsConfiguration()[:enabled] != false;
                } catch (e) {
                }
            }
            on = start as Boolean;
        }
        var next = want && (start as Boolean);
        if (next == on) {
            return;
        }
        try {
            // A false leaves it as it was, to be asked again on the next frame.
            if (WatchUi.configureTouchEvents({:enabled => next} as WatchUi.TouchEventSettings)) {
                on = next;
            }
        } catch (e) {
            works = false;
        }
    }

    // The game's view shows again: a watch that threw is asked again.
    function retry() as Void {
        works = true;
    }

}
