import Toybox.Lang;
import Toybox.Math;


// The ship's constants and the pure arithmetic of motion (design/DESIGN.md, 5.2, 7, 9.2).
module Physics {

    // The longest step a frame may take, in seconds. Every speed cap is set by it (7.4).
    const DT_CLAMP = 0.1;

    const SHIP_R = 0.06;
    const SHIELD_R = 0.095;
    // The ship's nose, where a bullet starts, from its centre.
    const NOSE = 0.072;
    const KICK = 0.18;
    const VMAX = 0.6;
    // The square of 0.004, below which drag stops the ship.
    const STOPPED = 0.000016;

    const BULLET_V = 1.3;
    const BULLET_R = 0.014;

    // Antipodal wrap: what an object at squared distance d2 from the centre has its position
    // multiplied by: 1 inside the limit, and past it the factor that puts it just inside on the
    // far side, so that it cannot flip back on the next frame.
    function wrapFactor(d2 as Float, margin as Float) as Float {
        var lim = 1.0 + margin;
        if (d2 <= lim * lim) {
            return 1.0;
        }
        return -0.995 * lim / Math.sqrt(d2).toFloat();
    }

    // What a velocity (x, y) is multiplied by to keep its length within max.
    function capFactor(x as Float, y as Float, max as Float) as Float {
        var v2 = x * x + y * y;
        return v2 > max * max ? max / Math.sqrt(v2).toFloat() : 1.0;
    }

    // The share of its speed the ship keeps after dt seconds of drag: exponential, so that it
    // does not depend on how the time is cut into frames. tau 0 is no drag.
    function dragFactor(dt as Float, tau as Float) as Float {
        return tau > 0.0 ? Math.pow(Math.E, -dt / tau).toFloat() : 1.0;
    }

    // Whether the segment from a to b passes within rr of c: a bullet moves further in a frame
    // than a small rock is wide (B.1).
    function segHit(ax as Float, ay as Float, bx as Float, by as Float,
            cx as Float, cy as Float, rr as Float) as Boolean {
        var dx = bx - ax;
        var dy = by - ay;
        var l2 = dx * dx + dy * dy;
        var px = ax - cx;
        var py = ay - cy;
        if (l2 > 0.0) {
            var t = -(px * dx + py * dy) / l2;
            if (t >= 1.0) {
                px = bx - cx;
                py = by - cy;
            } else if (t > 0.0) {
                px += t * dx;
                py += t * dy;
            }
        }
        return px * px + py * py < rr * rr;
    }

}
