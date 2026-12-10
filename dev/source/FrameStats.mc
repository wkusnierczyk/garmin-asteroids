import Toybox.Application.Storage;
import Toybox.Lang;


// How long the frames took, as a distribution of whole milliseconds, kept across restarts so
// that a day's play can be read off one screen (design/DESIGN.md, 18.3, 18.5).
class FrameStats {

    // The last count holds everything from there up.
    static const BUCKETS = 251;

    private var _key as String;
    private var _counts as Array<Number>;
    private var _total as Number = 0;
    private var _worst as Number = 0;

    function initialize(key as String) {
        _key = key;
        _counts = World.numbers(BUCKETS);
        var saved = Storage.getValue(key);
        if (saved instanceof Lang.Array && saved.size() == BUCKETS + 1) {
            var values = saved as Array<Number>;
            for (var i = 0; i < BUCKETS; i++) {
                _counts[i] = values[i];
                _total += values[i];
            }
            _worst = values[BUCKETS];
        }
    }

    function add(ms as Number) as Void {
        // Apart from the line below: monkeyc 9.3.0 crashes on a choice within an index under ++.
        var bucket = ms < BUCKETS ? ms : BUCKETS - 1;
        _counts[bucket]++;
        _total++;
        if (ms > _worst) {
            _worst = ms;
        }
    }

    function clear() as Void {
        _counts = World.numbers(BUCKETS);
        _total = 0;
        _worst = 0;
        save();
    }

    function save() as Void {
        var values = _counts.slice(0, null) as Array<Number>;
        values.add(_worst);
        Storage.setValue(_key, values as Array<Storage.ValueType>);
    }

    function total() as Number {
        return _total;
    }

    // The time that this share of the frames, 0 to 1, stayed within.
    function within(share as Float) as Number {
        var left = _total * share;
        for (var i = 0; i < BUCKETS; i++) {
            left -= _counts[i];
            if (left <= 0) {
                return i;
            }
        }
        return BUCKETS - 1;
    }

    // Median, 95th percentile, worst.
    function text() as String {
        return within(0.5) + " / " + within(0.95) + " / " + _worst;
    }

}
