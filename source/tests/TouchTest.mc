import Toybox.Lang;
import Toybox.Test;


(:test)
class TouchTest {

    // A player who had touch off keeps it off: the game never turns it on (6.6). The module's state
    // is put back after.
    (:test)
    static function touchStaysOffForAPlayerWhoTurnedItOff(logger as Test.Logger) as Boolean {
        var start = Touch.start;
        var on = Touch.on;
        Touch.start = false;
        Touch.on = false;
        Touch.set(true);
        Test.assert(!Touch.on);
        Touch.start = start;
        Touch.on = on;
        return true;
    }

}
