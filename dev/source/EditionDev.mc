import Toybox.Application.Properties;
import Toybox.Lang;
import Toybox.Sensor;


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

    function hasAccelerometer() as Boolean {
        return Sensor has :registerSensorDataListener;
    }

    function config() as Config {
        return isPremium() ? new PremiumConfig() : new Config();
    }

    function shield() as NoShield {
        return isPremium() ? new Shield() : new NoShield();
    }

    function autopilot() as NoAutopilot {
        return isPremium() ? new Autopilot() : new NoAutopilot();
    }

    function rockPhysics() as NoRockPhysics {
        return isPremium() ? new RockPhysics() : new NoRockPhysics();
    }

    function selfHit() as NoSelfHit {
        return isPremium() ? new SelfHit() : new NoSelfHit();
    }

    function motion() as NoMotion {
        return isPremium() ? new LoggedMotion() : new NoMotion();
    }

    function probe() as NoProbe {
        return new Probe();
    }

}
