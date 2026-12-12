import Toybox.Lang;


// The cap the watch's own frames set on the waves (design/DESIGN.md, 8.4). The view hands over the
// interval of every frame in a wave; when the wave ends, its 95th percentile decides how many large
// rocks the next may have. It reads no clock, so a test feeds it figures, and a game no one times,
// as in every test, never moves the cap. Made once with the game: a frame only counts, and nothing
// is allocated after.
class Pace {

    // Milliseconds. Over BOUND, the next wave has no more rocks than this one; over FAR, one fewer.
    // FAR is Physics.DT_CLAMP: a longer frame steps the game by less time than passed.
    static const BOUND = 90;
    static const FAR = 100;
    // Fewer frames than this decide nothing: a second of play at 20 frames a second.
    static const FRAMES = 20;
    // The intervals by 5 ms: bucket b holds those over 5 (b - 1) and up to 5 b ms, so that a
    // percentile reads as the bucket's top, and BOUND and FAR fall on the buckets' edges. The last
    // holds everything over 195 ms.
    static const STEP = 5;
    static const BUCKETS = 41;

    // The most large rocks a wave may have, from Rocks.WAVE_MAX at a new game.
    var cap as Number = Rocks.WAVE_MAX;
    // The 95th percentile of the last wave that ended, in ms, or -1 with none or too few frames.
    var last as Number = -1;

    private var _counts as Array<Number> = new [BUCKETS] as Array<Number>;
    private var _frames as Number = 0;
    // The large rocks the wave in progress began with, 0 before the first.
    private var _rocks as Number = 0;

    function initialize() {
        clear();
    }

    // The next wave's cap, after a wave of so many large rocks whose 95th percentile was p95 ms.
    static function nextCap(cap as Number, rocks as Number, p95 as Number) as Number {
        if (p95 > FAR) {
            return rocks > 1 ? rocks - 1 : 1;
        }
        if (p95 > BOUND) {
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

    // A wave starts, or starts again (12.2), with so many large rocks.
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
        last = percentile95();
        if (last >= 0) {
            cap = nextCap(cap, _rocks, last);
        }
        _rocks = 0;
        clear();
    }

    // The time 95 % of the wave's frames stayed within, to the 5 ms above, or -1 with too few.
    function percentile95() as Number {
        if (_frames < FRAMES) {
            return -1;
        }
        var need = _frames - _frames / 20;
        var seen = 0;
        for (var b = 0; b < BUCKETS; b++) {
            seen += _counts[b];
            if (seen >= need) {
                return b * STEP;
            }
        }
        return (BUCKETS - 1) * STEP;
    }

    private function clear() as Void {
        for (var b = 0; b < BUCKETS; b++) {
            _counts[b] = 0;
        }
        _frames = 0;
    }

}
