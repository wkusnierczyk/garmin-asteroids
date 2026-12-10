import Toybox.Application.Properties;
import Toybox.Lang;


// The development build's answers: either edition's, by the switch in its pause menu, which is a
// property so that it outlives the app (design/DESIGN.md, 17.1, 17.2).
(:dev)
module Edition {

    const SWITCH = "devPremium";

    function isPremium() as Boolean {
        return PropertyUtils.getChoice(SWITCH, 1, 2) == 1;
    }

    function toggle() as Void {
        Properties.setValue(SWITCH, isPremium() ? 0 : 1);
    }

    function label() as String {
        return isPremium() ? "DEV: PREMIUM" : "DEV: LITE";
    }

}
