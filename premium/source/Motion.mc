import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;


// The wrist: tilt steering and the shake (design/DESIGN.md, 11, 12).
//
// The two read the accelerometer in different ways. The data listener gives every sample at 25 Hz
// but hands them over a whole second at a time (its period is in seconds, 1 at least: the SDK's
// Sensor.registerSensorDataListener), which suits finding a shake and is far too late to steer
// by. So tilt asks Sensor.getInfo() for the newest sample in every frame. The listener runs for
// tilt too: some watches leave the sensor off without one (the SDK's Sensor.Info.accel).
//
// The watch's axes (11.2): x runs across the face and grows as 3 o'clock goes down, as tilting
// right shows; y runs along it and, by right-handed axes, grows as 12 o'clock goes down. Each
// angle is taken against the other two axes, so that neither depends on which way z points.
class Motion extends NoMotion {

    static const ROLL_SIGN = 1.0;
    static const PITCH_SIGN = 1.0;

    // Degrees: below the first nothing happens, from the second on everything does.
    static const ROLL_DEAD = 4.0;
    static const PITCH_DEAD = 5.0;
    static const FULL = 22.0;
    // Seconds for a whole turn at full roll.
    static const TURN_PERIOD = 1.6;
    // Radii per second squared, at full pitch.
    static const THRUST = 0.55;
    static const BRAKE = 0.9;
    // The filter's time constant, in seconds.
    static const FILTER = 0.12;
    static const DEGREES = 57.29578;
    // A sample this far from 1 g, in g, is a jolt, and for this long after one, in seconds, the
    // tilt keeps its last value: a shake must not steer (12.3).
    static const JOLT = 0.8;
    static const JOLT_HOLD = 0.4;

    // Where the filter is heading. A test sets these in place of the sensor.
    var rollTo as Float = 0.0;
    var pitchTo as Float = 0.0;

    private var _on as Boolean = false;
    private var _tilt as Boolean = false;
    // Samples left in which a shake on either axis is the tail of the last one.
    private var _quiet as Number = 0;
    private var _capture as Boolean = true;
    private var _neutralRoll as Float = 0.0;
    private var _neutralPitch as Float = 0.0;
    private var _hold as Float = 0.0;
    private var _shaken as Boolean = false;
    // Whether a shake counts. The listener runs for tilt alone too, and a shake found then is
    // dropped while the setting is off and when it turns on, or turning it on would restart a
    // wave for a shake made before.
    private var _shake as Boolean = false;
    // The two axes of the watch's face, since a shake may go along either.
    private var _alongX as ShakeDetector = new ShakeDetector();
    private var _alongY as ShakeDetector = new ShakeDetector();

    function initialize() {
        NoMotion.initialize();
    }

    function run(on as Boolean, cfg as Config) as Void {
        var want = on && (cfg.tilt || cfg.shake || listens());
        _tilt = want && cfg.tilt;
        var shake = want && cfg.shake;
        if (shake != _shake) {
            _shaken = false;
        }
        _shake = shake;
        if (!shake) {
            _shaken = false;
        }
        if (want == _on) {
            return;
        }
        _on = want;
        if (want) {
            _alongX = new ShakeDetector();
            _alongY = new ShakeDetector();
            _shaken = false;
            try {
                Sensor.registerSensorDataListener(method(:onSamples),
                    { :period => 1, :accelerometer => { :enabled => true, :sampleRate => ShakeDetector.RATE } });
            } catch (e) {
                // No listener to have: there is no shake, and tilt has what getInfo() gives.
            }
        } else {
            Sensor.unregisterSensorDataListener();
        }
    }

    // Whether the listener runs whatever the settings say: never here; the development build's
    // instruments while they log the samples.
    function listens() as Boolean {
        return false;
    }

    function capture() as Void {
        _capture = true;
        roll = 0.0;
        pitch = 0.0;
        rollTo = 0.0;
        pitchTo = 0.0;
    }

    // A second's samples, in thousandths of g.
    function onSamples(data as Sensor.SensorData) as Void {
        var accel = data.accelerometerData;
        if (accel == null) {
            return;
        }
        findShake(accel.x, accel.y);
    }

    function findShake(x as Array<Number>, y as Array<Number>) as Void {
        for (var i = 0; i < x.size() && i < y.size(); i++) {
            // Both are fed whatever the other says, to keep their time.
            var across = _alongX.feedRaw(x[i] / 1000.0);
            var along = _alongY.feedRaw(y[i] / 1000.0);
            _quiet--;
            if ((across || along) && _quiet <= 0) {
                _shaken = true;
                _quiet = ShakeDetector.REFRACTORY;
            }
        }
    }

    function takeShake() as Boolean {
        var was = _shaken;
        _shaken = false;
        return was;
    }

    function update(dt as Float) as Void {
        _hold -= dt;
        if (_tilt) {
            var accel = Sensor.getInfo().accel;
            if (accel != null && accel.size() >= 3) {
                sample(accel[0] / 1000.0, accel[1] / 1000.0, accel[2] / 1000.0);
            }
        }
        var k = 1.0 - Math.pow(Math.E, -dt / FILTER).toFloat();
        roll += (rollTo - roll) * k;
        pitch += (pitchTo - pitch) * k;
    }

    // A reading, in g: the attitude it shows, relative to the neutral one.
    function sample(x as Float, y as Float, z as Float) as Void {
        var g = Math.sqrt(x * x + y * y + z * z);
        if (g > 1.0 + JOLT || g < 1.0 - JOLT) {
            _hold = JOLT_HOLD;
        }
        if (_hold > 0.0) {
            return;
        }
        // Tilting right (3 o'clock down) turns right; tipping 12 o'clock away thrusts.
        var r = ROLL_SIGN * DEGREES * Math.atan2(x, Math.sqrt(y * y + z * z)).toFloat();
        var p = PITCH_SIGN * DEGREES * Math.atan2(y, Math.sqrt(x * x + z * z)).toFloat();
        if (_capture) {
            _capture = false;
            _neutralRoll = r;
            _neutralPitch = p;
        }
        rollTo = halfTurn(r - _neutralRoll);
        pitchTo = halfTurn(p - _neutralPitch);
    }

    // An angle brought into -180 .. 180. Both angles lie within -90 .. 90, so their difference
    // from the neutral one never needs it: a guard, should the angles change again.
    static function halfTurn(degrees as Float) as Float {
        if (degrees > 180.0) {
            return degrees - 360.0;
        }
        return degrees < -180.0 ? degrees + 360.0 : degrees;
    }

    // -1 to 1: nothing within the dead zone, everything from full on (11.1).
    static function band(value as Float, dead as Float, full as Float) as Float {
        var size = value < 0.0 ? -value : value;
        if (size <= dead) {
            return 0.0;
        }
        var share = (size - dead) / (full - dead);
        if (share > 1.0) {
            share = 1.0;
        }
        return value < 0.0 ? -share : share;
    }

    function turnRate(headings as Number) as Float {
        return band(roll, ROLL_DEAD, FULL) * headings / TURN_PERIOD;
    }

    function drive(g as Game, dt as Float) as Float {
        var p = band(pitch, PITCH_DEAD, FULL);
        if (p > 0.0) {
            g.vx += THRUST * p * g.headings.dx[g.h] * dt;
            g.vy += THRUST * p * g.headings.dy[g.h] * dt;
            return p;
        }
        if (p < 0.0 && g.cfg.noseFire) {
            // Nose up fires instead, as a held fire button does: the first shot at once, then at
            // the autofire rate; the ship slows by drag alone.
            g.fire(Game.AUTOFIRE);
        } else if (p < 0.0) {
            // Braking shrinks the speed toward zero and stops there.
            var speed = Math.sqrt(g.vx * g.vx + g.vy * g.vy).toFloat();
            if (speed > 0.0) {
                var slower = speed + BRAKE * p * dt;
                var k = slower > 0.0 ? slower / speed : 0.0;
                g.vx *= k;
                g.vy *= k;
            }
        }
        return 0.0;
    }

}
