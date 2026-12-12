import Toybox.Lang;
import Toybox.Test;


(:test)
class TouchTest {

    // Switching touch off and on again never throws, and follows what was asked, or gives up
    // for good on a watch that refuses (#24).
    (:test)
    static function touchFollowsOrGivesUp(logger as Test.Logger) as Boolean {
        Touch.set(false);
        Test.assert(!Touch.on || !Touch.works);
        Touch.set(true);
        Test.assert(Touch.on || !Touch.works);
        return true;
    }

}
