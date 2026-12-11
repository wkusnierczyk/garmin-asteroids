import Toybox.Lang;


// Lite's answers to what differs between the builds (design/DESIGN.md, 17.2). Premium's and the
// development build's Edition are in their own trees, and each build compiles exactly one: a
// jungle that dropped its exclusion fails the build with a redefinition.
(:lite)
module Edition {

    function isPremium() as Boolean {
        return false;
    }

    // What the title screen calls the build.
    function label() as String {
        return "LITE";
    }

}
