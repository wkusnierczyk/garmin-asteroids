import Toybox.Application.Properties;
import Toybox.Lang;


// Premium's settings, as the game plays by them (design/DESIGN.md, 16.1). What is stored is each
// setting's index into its values.
class PremiumConfig extends Config {

    static const HEADINGS = [16, 32, 64] as Array<Number>;
    static const RANGES = [0.5, 1.0, 1.5, 2.0] as Array<Float>;
    static const SHIELDS = [0, 1, 2, Config.PERMANENT] as Array<Number>;
    static const RECHARGES = [2, 4, 8] as Array<Number>;
    static const DRAGS = [0.0, 4.0, 1.5] as Array<Float>;
    // In tilt and tap mode, the button the level button falls back to when the phone gave it the
    // fire button's: the first of START, DOWN, UP and BACK that fire does not have (#37).
    static const LEVEL_FALLBACK = [1, 2, 0, 3] as Array<Number>;

    // The level button for a fire button, when the two would be the same.
    static function levelBesides(fire as Number) as Number {
        for (var i = 0; i < LEVEL_FALLBACK.size(); i++) {
            if (LEVEL_FALLBACK[i] != fire) {
                return LEVEL_FALLBACK[i];
            }
        }
        return LEVEL_FALLBACK[0];
    }

    function initialize() {
        Config.initialize();
        // Never without the accelerometer: tilt mode has no button that turns (11.2).
        tilt = Edition.hasAccelerometer() && read("steer", 2) == 1;
        layout = read("layout", Layouts.PREFIXES.size());
        // A reset set on the phone is applied here, and set back to keep (16.3).
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            if (read(Layouts.PREFIXES[l] + "Reset", 2) == 1) {
                Layouts.reset(l);
            }
        }
        for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
            buttons[b] = Layouts.actionOf(read(Layouts.PREFIXES[layout] + Layouts.BUTTONS[b], Layouts.CHOICES.size()));
        }
        // Never the same button: the watch's menu cannot set them so, the phone can. Fire keeps it,
        // and the level button moves, stored so that the watch's menu shows it (#37).
        tiltFire = read("tiltFire", 4);
        tiltLevel = read("tiltLevel", 4);
        if (tiltLevel == tiltFire) {
            tiltLevel = levelBesides(tiltFire);
            try {
                Properties.setValue("tiltLevel", tiltLevel);
            } catch (e) {
            }
        }
        noseFire = read("noseUp", 2) == 1;
        thrust = read("thrust", 2) == 1;
        kickOnPress = read("kickTiming", 2) == 1;
        headings = HEADINGS[read("headings", 3)];
        shake = read("shake", 2) == 1;
        continuousFire = read("fireMode", 2) == 1;
        range = RANGES[read("range", 4)];
        selfShoot = read("selfShoot", 2) == 1;
        // The assists act only with Auto mode on; off, each keeps its own setting (13, #56).
        var auto = read("autoMode", 2) == 1;
        autoShoot = auto && read("autoShoot", 2) == 1;
        autoRotate = auto && read("autoRotate", 2) == 1;
        autoThrust = auto && read("autoThrust", 2) == 1;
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
