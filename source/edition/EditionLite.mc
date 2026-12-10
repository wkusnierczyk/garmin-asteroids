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

    // Whether the settings that read the wrist are offered. Lite only shows them.
    function hasAccelerometer() as Boolean {
        return true;
    }

    function config() as Config {
        return new Config();
    }

    function shield() as NoShield {
        return new NoShield();
    }

    function autopilot() as NoAutopilot {
        return new NoAutopilot();
    }

    function rockPhysics() as NoRockPhysics {
        return new NoRockPhysics();
    }

    function selfHit() as NoSelfHit {
        return new NoSelfHit();
    }

    function motion() as NoMotion {
        return new NoMotion();
    }

    function probe() as NoProbe {
        return new NoProbe();
    }

}
