import Toybox.Lang;
import Toybox.Math;


// What the shield and the assists foresee (design/DESIGN.md, B.2 to B.5). Pure arithmetic, all of
// it on positions and velocities relative to one of the two things that may meet.
module Solver {

    // No such time.
    const NEVER = -1.0;

    // When something at (px, py), moving at (vx, vy), first comes within r of the origin: 0 if it
    // is already, NEVER if it moves away or passes wide.
    function contactTime(px as Float, py as Float, vx as Float, vy as Float, r as Float) as Float {
        var c = px * px + py * py - r * r;
        if (c <= 0.0) {
            return 0.0;
        }
        var b = px * vx + py * vy;
        if (b >= 0.0) {
            return NEVER;
        }
        var v2 = vx * vx + vy * vy;
        var disc = b * b - v2 * c;
        if (disc < 0.0) {
            return NEVER;
        }
        return (-b - Math.sqrt(disc).toFloat()) / v2;
    }

    // The square of the nearest that something at (px, py), moving at (vx, vy), comes to the
    // origin within the next horizon seconds.
    function nearest2(px as Float, py as Float, vx as Float, vy as Float, horizon as Float) as Float {
        var v2 = vx * vx + vy * vy;
        var t = v2 > 0.0 ? -(px * vx + py * vy) / v2 : 0.0;
        if (t < 0.0) {
            t = 0.0;
        } else if (t > horizon) {
            t = horizon;
        }
        var x = px + vx * t;
        var y = py + vy * t;
        return x * x + y * y;
    }

    // When a bullet of speed b fired now meets something at (px, py), moving at (ux, uy)
    // relative to the gun: the earliest positive t with |p + u t| = b t, or NEVER.
    function interceptTime(px as Float, py as Float, ux as Float, uy as Float, b as Float) as Float {
        var qa = ux * ux + uy * uy - b * b;
        var qb = 2 * (px * ux + py * uy);
        var qc = px * px + py * py;
        if (qa > -0.000001 && qa < 0.000001) {
            return qb < 0.0 ? -qc / qb : NEVER;
        }
        var disc = qb * qb - 4 * qa * qc;
        if (disc < 0.0) {
            return NEVER;
        }
        var root = Math.sqrt(disc).toFloat();
        var t1 = (-qb - root) / (2 * qa);
        var t2 = (-qb + root) / (2 * qa);
        if (t1 > 0.0 && (t2 <= 0.0 || t1 < t2)) {
            return t1;
        }
        return t2 > 0.0 ? t2 : NEVER;
    }

    // The heading step, of count, nearest to the direction of (x, y).
    function stepToward(x as Float, y as Float, count as Number) as Number {
        var step = Math.round(Math.atan2(x, -y) / Sines.TWO_PI * count).toNumber() % count;
        return step < 0 ? step + count : step;
    }

}
