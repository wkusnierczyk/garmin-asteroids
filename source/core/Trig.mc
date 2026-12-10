import Toybox.Lang;
import Toybox.Math;


// Makes Trig's tables. A module of its own: a module variable whose first value comes from a
// function of the same module is a Circular Dependency Error when the app starts, though it
// compiles (SDK 9.3.0).
module Sines {

    const TWO_PI = 6.2831853;

    // count sines, a whole turn apart in even steps, starting at the given angle.
    function table(count as Number, from as Float) as Array<Float> {
        var values = new [count] as Array<Float>;
        for (var i = 0; i < count; i++) {
            values[i] = Math.sin(from + TWO_PI * i / count).toFloat();
        }
        return values;
    }

}


// Sines and cosines by table, so that no frame calls Math.sin. Angles run clockwise from
// straight up, as headings do (design/DESIGN.md, 5.1), so a direction is (sin, -cos).
module Trig {

    // Steps of a whole turn in SIN; a power of two, so an index wraps with a mask.
    const STEPS = 256;
    const MASK = 255;
    const QUARTER = 64;
    // Steps per radian.
    const PER_RADIAN = 40.743665;

    // The sine of each step. The cosine of step i is SIN[(i + QUARTER) & MASK].
    var SIN as Array<Float> = Sines.table(STEPS, 0.0);

}


// The direction of each heading step, for 16, 32 or 64 steps: (dx[h], dy[h]), y down.
class Headings {

    var count as Number;
    var dx as Array<Float>;
    var dy as Array<Float>;

    function initialize(steps as Number) {
        count = steps;
        dx = Sines.table(steps, 0.0);
        // -cos(a) is sin(a - a quarter turn).
        dy = Sines.table(steps, -Sines.TWO_PI / 4);
    }

    // h brought into 0 .. count - 1.
    function wrap(h as Number) as Number {
        var m = h % count;
        return m < 0 ? m + count : m;
    }

    // The heading among this many steps nearest to step h of another count (16.2).
    function remap(h as Number, from as Number) as Number {
        return wrap(Math.round(h.toFloat() * count / from).toNumber());
    }

}
