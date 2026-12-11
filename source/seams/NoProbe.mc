import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;


// No instruments. Both store editions', and what the development build's Probe extends
// (design/DESIGN.md, 17.1).
class NoProbe {

    function initialize() {
    }

    // A frame came: the time since the last, and what its update took, in milliseconds.
    function onFrame(interval as Number, update as Number) as Void {
    }

    // The frame was drawn, in so many milliseconds. Anything to show goes over it.
    function onDrawn(dc as Graphics.Dc, g as Game, draw as Number) as Void {
    }

    // An input event, by the name of its callback, with its key or -1.
    function onInput(event as String, key as Number) as Void {
    }

    // Adds the instruments' rows to the pause menu.
    function addRows(menu as WatchUi.Menu2) as Void {
    }

    // The app is closing.
    function onStop() as Void {
    }

    // Select on a row: whether it was one of the instruments'.
    function onRow(item as WatchUi.MenuItem, g as Game) as Boolean {
        return false;
    }

}
