import Toybox.Lang;


// Premium's settings, as the game plays by them (design/DESIGN.md, 16.1). What is stored is each
// setting's index into its values.
class PremiumConfig extends Config {

    static const HEADINGS = [16, 32, 64] as Array<Number>;
    static const RANGES = [0.5, 1.0, 1.5, 2.0] as Array<Float>;
    static const SHIELDS = [0, 1, 2, Config.PERMANENT] as Array<Number>;
    static const RECHARGES = [2, 4, 8] as Array<Number>;
    static const DRAGS = [0.0, 4.0, 1.5] as Array<Float>;

    function initialize() {
        Config.initialize();
        layout = read("layout", 3);
        // A reset set on the phone is applied here, and set back to keep (16.3).
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            if (read(Layouts.PREFIXES[l] + "Reset", 2) == 1) {
                Layouts.reset(l);
            }
        }
        for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
            buttons[b] = read(Layouts.PREFIXES[layout] + Layouts.BUTTONS[b], 5);
        }
        tilt = read("steer", 2) == 1;
        thrust = read("thrust", 2) == 1;
        kickOnPress = read("kickTiming", 2) == 1;
        headings = HEADINGS[read("headings", 3)];
        shake = read("shake", 2) == 1;
        range = RANGES[read("range", 4)];
        selfShoot = read("selfShoot", 2) == 1;
        autoShoot = read("autoShoot", 2) == 1;
        autoRotate = read("autoRotate", 2) == 1;
        autoThrust = read("autoThrust", 2) == 1;
        shield = SHIELDS[read("shield", 4)];
        recharge = RECHARGES[read("recharge", 3)];
        bounceByMass = read("bounce", 2) == 1;
        rocks = read("asteroids", 2) == 0;
        rockHits = read("astHits", 3);
        ramped = read("difficulty", 2) == 1;
        tau = DRAGS[read("drag", 3)];
    }

    private function read(key as String, count as Number) as Number {
        return PropertyUtils.getChoice(key, SettingRows.defaultOf(key), count);
    }

}
