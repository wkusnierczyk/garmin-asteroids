import Toybox.Lang;
import Toybox.Math;


// Tells a shake from a flick (design/DESIGN.md, 12.1, B.7): three peaks of alternating sign
// within 0.8 s. A hard flick can peak as high, but once. Fed one axis at 25 Hz, for as long as
// the game runs, so it keeps only the last peaks' times.
class ShakeDetector {

    static const RATE = 25;
    // g, with gravity removed.
    static const THRESHOLD = 1.5;
    // Samples: 0.8 s and 2 s.
    static const WINDOW = 20;
    static const REFRACTORY = 50;
    // The share of a new sample in the running mean that stands for gravity: 1 - exp(-dt / 0.5 s).
    static const GRAVITY = 0.0769;

    private var _mean as Float? = null;
    private var _i as Number = 0;
    private var _quietUntil as Number = 0;
    private var _sign as Number = 0;
    // When the last peak and the one before it came; the count is of those known, up to 2.
    private var _peaks as Number = 0;
    private var _last as Number = 0;
    private var _previous as Number = 0;

    function initialize() {
    }

    // A raw sample, in g, gravity included. Whether it completes a shake.
    function feedRaw(a as Float) as Boolean {
        var mean = _mean;
        mean = mean == null ? a : mean + (a - mean) * GRAVITY;
        _mean = mean;
        return feed(a - mean);
    }

    // A sample without gravity.
    function feed(a as Float) as Boolean {
        _i++;
        if (a < THRESHOLD && a > -THRESHOLD) {
            return false;
        }
        var sign = a > 0.0 ? 1 : -1;
        if (_peaks > 0 && _i - _last > WINDOW) {
            _peaks = 0;
        } else if (_peaks > 0 && sign == _sign) {
            return false;
        }
        var shaken = _peaks == 2 && _i - _previous <= WINDOW && _i >= _quietUntil;
        _previous = _last;
        _last = _i;
        _sign = sign;
        if (_peaks < 2) {
            _peaks++;
        }
        if (shaken) {
            _peaks = 0;
            _quietUntil = _i + REFRACTORY;
        }
        return shaken;
    }

}
