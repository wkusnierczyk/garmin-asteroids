import Toybox.Lang;


// No shield: contact kills. Lite's, and what Premium's Shield extends (design/DESIGN.md, 17.2).
class NoShield {

    static const READY = 0;
    static const ACTIVE = 1;
    static const RECHARGING = 2;

    var phase as Number = READY;
    // Seconds left in a timed phase, and its length.
    var left as Float = 0.0;
    var span as Float = 0.0;

    function initialize() {
    }

    function reset() as Void {
    }

    // A step of its timer. The first count rocks are the ones that can touch it.
    function update(g as Game, dt as Float, count as Number) as Void {
    }

    function isActive() as Boolean {
        return false;
    }

    // Bounces the first count rocks off the shield.
    function collide(g as Game, count as Number) as Void {
    }

    // Both rotate buttons are down. Whether that is the shield's: if not, they only cancel out.
    function onChord(g as Game) as Boolean {
        return false;
    }

}
