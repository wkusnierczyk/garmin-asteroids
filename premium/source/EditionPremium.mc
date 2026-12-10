import Toybox.Lang;


// Premium's answers to what differs between the builds; Lite's are in source/edition. The
// development build excludes this one and has its own.
(:premium)
module Edition {

    function isPremium() as Boolean {
        return true;
    }

    function label() as String {
        return "PREMIUM";
    }

}
