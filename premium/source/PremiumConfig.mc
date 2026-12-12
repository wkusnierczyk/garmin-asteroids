import Toybox.Application.Properties;
import Toybox.Application.Storage;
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

    // Where the game keeps the layouts' buttons as it last read them, A's four choices then B's, C's
    // and D's, so that it can tell which button the phone changed (#65).
    static const SEEN = "layoutsSeen";

    // A layout's buttons with each choice on exactly one of them (6.2, #65), from their choices as
    // stored and as last read, or null with none. A button whose choice is not what was last read
    // keeps it first, then the others in order UP, START, DOWN, BACK; a button whose choice another
    // has kept takes the first choice no button has. With one button changed, that is the choice it
    // gave up: the two swap.
    static function whole(choices as Array<Number>, last as Array<Number>?) as Array<Number> {
        var count = Layouts.CHOICES.size();
        var out = [-1, -1, -1, -1] as Array<Number>;
        var taken = [false, false, false, false] as Array<Boolean>;
        for (var pass = 0; pass < 2; pass++) {
            for (var b = 0; b < count; b++) {
                var changed = last != null && last[b] != choices[b];
                if (out[b] < 0 && changed == (pass == 0) && !taken[choices[b]]) {
                    out[b] = choices[b];
                    taken[choices[b]] = true;
                }
            }
        }
        for (var b = 0; b < count; b++) {
            for (var c = 0; out[b] < 0 && c < count; c++) {
                if (!taken[c]) {
                    out[b] = c;
                    taken[c] = true;
                }
            }
        }
        return out;
    }

    // The layouts' buttons as last read, or null if none were or what is kept is not sixteen choices.
    static function seen() as Array<Number>? {
        var kept = null;
        try {
            kept = Storage.getValue(SEEN);
        } catch (e) {
        }
        if (!(kept instanceof Array) || kept.size() != Layouts.PREFIXES.size() * Layouts.BUTTONS.size()) {
            return null;
        }
        for (var i = 0; i < kept.size(); i++) {
            var choice = kept[i];
            if (!(choice instanceof Number) || choice < 0 || choice >= Layouts.CHOICES.size()) {
                return null;
            }
        }
        return kept as Array<Number>;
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
        // Every layout gives each action to one button. The watch's menu keeps it so; the phone can
        // give one action to two buttons, and the layout is made whole here and stored (#65).
        var before = seen();
        var all = [] as Array<Number>;
        // A repair not stored keeps the record as it was: stored, the next read would take the
        // unstored value for a change and undo the player's.
        var stored = true;
        for (var l = 0; l < Layouts.PREFIXES.size(); l++) {
            var prefix = Layouts.PREFIXES[l];
            var choices = [] as Array<Number>;
            for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                choices.add(read(prefix + Layouts.BUTTONS[b], Layouts.CHOICES.size()));
            }
            var at = l * Layouts.BUTTONS.size();
            var fixed = whole(choices, before == null ? null : before.slice(at, at + Layouts.BUTTONS.size()));
            for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                if (fixed[b] != choices[b]) {
                    try {
                        Properties.setValue(prefix + Layouts.BUTTONS[b], fixed[b]);
                    } catch (e) {
                        stored = false;
                    }
                }
            }
            if (l == layout) {
                for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                    buttons[b] = Layouts.actionOf(fixed[b]);
                }
            }
            all.addAll(fixed);
        }
        if (stored && (before == null || !before.toString().equals(all.toString()))) {
            try {
                Storage.setValue(SEEN, all as Array<Storage.ValueType>);
            } catch (e) {
            }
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
        // The assists, Auto-shield among them, act only with Auto mode on; off, each keeps its own
        // setting (13, #56, #70).
        var auto = read("autoMode", 2) == 1;
        autoShoot = auto && read("autoShoot", 2) == 1;
        autoRotate = auto && read("autoRotate", 2) == 1;
        autoThrust = auto && read("autoThrust", 2) == 1;
        shield = auto ? SHIELDS[read("shield", 4)] : 0;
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
