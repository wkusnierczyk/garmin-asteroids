import Toybox.Lang;


// A seeded random generator, so that a wave's layout can be reproduced in a test: the linear
// congruential x <- 1664525 x + 1013904223 mod 2^32, which is what a Number's overflow does. Its
// top 24 bits are a Float exactly. tools/make-golden.py has the same one in JavaScript.
class Rng {

    private var _state as Number;

    function initialize(seed as Number) {
        _state = seed;
    }

    // The generator's next state, any Number: a rock's outline is drawn from one (Outline).
    function draw() as Number {
        _state = _state * 1664525 + 1013904223;
        return _state;
    }

    // 0 <= x < 1.
    function unit() as Float {
        return ((draw() >> 8) & 0xFFFFFF) / 16777216.0;
    }

    function between(low as Float, high as Float) as Float {
        return low + unit() * (high - low);
    }

}
