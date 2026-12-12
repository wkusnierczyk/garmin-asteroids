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

    // The button layout (6.2): A, the default and Lite's, B, C or D; and its buttons' actions, of UP,
    // START, DOWN and BACK, as Input's codes.
    static const LAYOUT_A = 0;
    static const LAYOUT_B = 1;
    static const LAYOUT_C = 2;
    static const LAYOUT_D = 3;
    var layout as Number = LAYOUT_A;
    var buttons as Array<Number> = [1, 2, 3, 4] as Array<Number>;
    // Steered by tilt, fired by tap (11): the control mode. In it the layout is not used: one
    // button levels tilt, one fires, and the other two do nothing (6.2).
    var tilt as Boolean = false;
    // Tilt and tap mode's buttons, UP, START, DOWN or BACK as 0 to 3; never the same one.
    var tiltLevel as Number = 1;
    var tiltFire as Number = 2;
    // In tilt and tap mode, pitching the nose up fires at the autofire rate rather than brakes (11.1).
    var noseFire as Boolean = false;
    // The kick is on, on whichever button the layout gives it (7.1, 6.2).
    var thrust as Boolean = true;
    // It kicks on the press, undone if the press opens the menu, rather than on a short release.
    var kickOnPress as Boolean = false;
    var headings as Number = 32;
    var shake as Boolean = false;
    // Fire is continuous (6.4): a press on the fire button switches it on, the next off, and a hold
    // adds nothing. Off, each press fires a shot and a hold autofires: Lite's, and Premium's default.
    var continuousFire as Boolean = false;
    // A bullet's range, in radii.
    var range as Float = 1.5;
    var selfShoot as Boolean = false;
    // The assists, each on only while Auto mode is on too (13): PremiumConfig reads the two into one.
    var autoShoot as Boolean = false;
    var autoRotate as Boolean = false;
    var autoThrust as Boolean = false;
    // Auto-shield, an assist too (#70): 0 with Auto mode off.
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
        buttons = Layouts.defaults(LAYOUT_A);
    }

    // Whether the ship can leave the centre.
    function canMove() as Boolean {
        return thrust || tilt;
    }

    // A layout with its preset's default buttons.
    function setLayout(next as Number) as Void {
        layout = next;
        buttons = Layouts.defaults(next);
    }

    function timedShield() as Boolean {
        return shield > 0;
    }

}
