import Toybox.Lang;


// The wrist is not read: no tilt, no shake. Lite's, and what Premium's Motion extends
// (design/DESIGN.md, 17.2).
class NoMotion {

    // Degrees from the attitude captured when the game started, filtered: roll to the right and
    // pitch down are positive.
    var roll as Float = 0.0;
    var pitch as Float = 0.0;

    function initialize() {
    }

    // Reads the sensor, or stops. Called every frame, with whether a game is being played.
    function run(on as Boolean, cfg as Config) as Void {
    }

    // The attitude from here on is the neutral one.
    function capture() as Void {
    }

    function update(dt as Float) as Void {
    }

    // The steps a second the roll turns the ship, for this many heading steps; 0 in the dead zone.
    function turnRate(headings as Number) as Float {
        return 0.0;
    }

    // Thrusts the ship by the pitch, or brakes it or fires by the nose up (11.1). Returns the
    // thrust, 0 to 1, for the flame.
    function drive(g as Game, dt as Float) as Float {
        return 0.0;
    }

    // Whether the watch was shaken since the last call.
    function takeShake() as Boolean {
        return false;
    }

}
