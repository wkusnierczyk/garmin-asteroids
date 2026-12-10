import Toybox.Lang;
import Toybox.Sensor;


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

    function hasAccelerometer() as Boolean {
        return Sensor has :registerSensorDataListener;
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
