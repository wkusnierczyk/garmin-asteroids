import Toybox.Lang;


// The cap the watch's own frames set on the waves (design/DESIGN.md, 8.4). The view hands over the
// interval of every frame in a wave; when the wave ends, the share of its time the clamp lost decides
// how many large rocks the next may have. It reads no clock, so a test feeds it figures, and a game no
// one times, as in every test, never moves the cap. Made once with the game: a frame only counts, and
// nothing is allocated after.
class Pace {

    // Physics.DT_CLAMP in ms: a frame longer than this steps the game by less time than passed.
    static const CLAMP = 100;
    // Per mille of a wave's time lost to the clamp: over HOLD, the next wave has no more rocks than
    // this one; over DROP, one fewer.
    static const HOLD = 20;
    static const DROP = 50;
    // Fewer frames than this decide nothing: a second of play at 20 frames a second.
    static const FRAMES = 20;
    // The intervals by 5 ms: bucket b holds those over 5 (b - 1) and up to 5 b ms, and the last
    // everything over 200 ms.
    static const STEP = 5;
    static const BUCKETS = 42;

    // The most large rocks a wave may have, from Rocks.WAVE_MAX at a new game.
    var cap as Number = Rocks.WAVE_MAX;
    // The per mille of the last ended wave's time that the clamp lost, or -1 with none or too few frames.
    var last as Number = -1;

    private var _counts as Array<Number> = new [BUCKETS] as Array<Number>;
    private var _frames as Number = 0;
    // The large rocks the wave in progress began with, 0 before the first or after one cut short.
    private var _rocks as Number = 0;

    function initialize() {
        clear();
    }

    // The next wave's cap, after a wave of so many large rocks that lost so many per mille of its time.
    static function nextCap(cap as Number, rocks as Number, lost as Number) as Number {
        if (lost > DROP) {
            return rocks > 1 ? rocks - 1 : 1;
        }
        if (lost > HOLD) {
            return rocks;
        }
        // The curve goes on: one rock more than this wave, if the cap held it.
        var more = rocks < Rocks.WAVE_MAX ? rocks + 1 : Rocks.WAVE_MAX;
        return cap > more ? cap : more;
    }

    // A new game: no cap.
    function reset() as Void {
        cap = Rocks.WAVE_MAX;
        last = -1;
        _rocks = 0;
        clear();
    }

    // A wave starts, or starts again (12.2), with so many large rocks; 0 for a wave cut short, which
    // then decides nothing.
    function start(rocks as Number) as Void {
        _rocks = rocks;
        clear();
    }

    // A frame of the wave took ms since the one before.
    function frame(ms as Number) as Void {
        if (ms < 0) {
            return;
        }
        var b = (ms + STEP - 1) / STEP;
        if (b >= BUCKETS) {
            b = BUCKETS - 1;
        }
        _counts[b] += 1;
        _frames++;
    }

    // The field is clear: the wave's figure, and the cap it sets.
    function end() as Void {
        if (_rocks == 0) {
            return;
        }
        last = lost();
        if (last >= 0) {
            cap = nextCap(cap, _rocks, last);
        }
        _rocks = 0;
        clear();
    }

    // The per mille of the wave's time that the clamp lost: each frame's time over CLAMP, summed,
    // against the frames' times, summed; or -1 with too few frames. A bucket counts at its middle, the
    // last at its lower edge, 200 ms.
    function lost() as Number {
        if (_frames < FRAMES) {
            return -1;
        }
        var total = 0;
        var over = 0;
        for (var b = 1; b < BUCKETS; b++) {
            var ms = b < BUCKETS - 1 ? b * STEP - STEP / 2 : (BUCKETS - 2) * STEP;
            total += _counts[b] * ms;
            if (ms > CLAMP) {
                over += _counts[b] * (ms - CLAMP);
            }
        }
        if (total == 0) {
            return 0;
        }
        // Within 32 bits: over times 1000 while that fits, else the total in seconds.
        return over < 2000000 ? over * 1000 / total : over / (total / 1000);
    }

    // A per mille as a percentage with one decimal, "1.5 %", or "-" for none.
    static function percent(perMille as Number) as String {
        return perMille < 0 ? "-" : perMille / 10 + "." + perMille % 10 + " %";
    }

    private function clear() as Void {
        for (var b = 0; b < BUCKETS; b++) {
            _counts[b] = 0;
        }
        _frames = 0;
    }

}
