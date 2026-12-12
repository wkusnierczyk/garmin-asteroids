import Toybox.Lang;


// What the game plays by. These are Lite's fixed values (design/DESIGN.md, A.9); Premium's
// PremiumConfig starts from them and reads its settings over them. The game reads the fields
// every frame, so they are plain values, not indices into a setting's list.
class Config {

    // Rock against rock (9.4).
    static const PASS = 0;
    static const BOUNCE = 1;
    static const SPLIT = 2;
    // A shield that never goes down; 0 is no shield, and any other value its seconds (10.1).
    static const PERMANENT = -1;

    // The button layout (6.2): A, B, or C, the default and Lite's.
    static const LAYOUT_A = 0;
    static const LAYOUT_B = 1;
    static const LAYOUT_C = 2;
    var layout as Number = LAYOUT_C;
    // Steered by tilt, fired by tap (11).
    var tilt as Boolean = false;
    // The kick is on: a tap on UP, or a press on BACK in layout C (7.1, 6.2).
    var thrust as Boolean = true;
    // It kicks on the press, undone if the press opens the menu, rather than on a short release.
    var kickOnPress as Boolean = false;
    var headings as Number = 32;
    var shake as Boolean = false;
    // A bullet's range, in radii.
    var range as Float = 1.5;
    var selfShoot as Boolean = false;
    var autoShoot as Boolean = false;
    var autoRotate as Boolean = false;
    var autoThrust as Boolean = false;
    var shield as Number = 0;
    // Seconds.
    var recharge as Number = 4;
    var bounceByMass as Boolean = true;
    var rocks as Boolean = true;
    var rockHits as Number = PASS;
    // Later waves are faster, not only larger (8.3).
    var ramped as Boolean = true;
    // The drag's time constant, seconds; 0 is none (7.2).
    var tau as Float = 1.5;

    function initialize() {
    }

    // Whether the ship can leave the centre.
    function canMove() as Boolean {
        return thrust || tilt;
    }

    function timedShield() as Boolean {
        return shield > 0;
    }

}
