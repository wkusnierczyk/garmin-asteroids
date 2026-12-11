import Toybox.Lang;
import Toybox.Math;


// Rocks bounce off each other, or split as well (design/DESIGN.md, 9.4). Masses go with r
// squared, the rocks being flat, so a large one is about ten times a small one. Every pair is
// tried in every frame, so the pair test is written out in the loop.
class RockPhysics extends NoRockPhysics {

    function initialize() {
        NoRockPhysics.initialize();
    }

    function collide(g as Game, count as Number) as Void {
        if (g.cfg.rockHits == Config.PASS) {
            return;
        }
        var w = g.w;
        var ax = w.ax;
        var ay = w.ay;
        var size = w.asize;
        var dead = w.adead;
        var ghost = w.aghost;
        var radius = Rocks.RADIUS;
        for (var i = 0; i < count; i++) {
            if (dead[i] || ghost[i] > 0.0) {
                continue;
            }
            var ri = radius[size[i]];
            for (var j = i + 1; j < count; j++) {
                var rr = ri + radius[size[j]];
                var dx = ax[j] - ax[i];
                if (dx >= rr || dx <= -rr) {
                    continue;
                }
                var dy = ay[j] - ay[i];
                var d2 = dx * dx + dy * dy;
                if (d2 >= rr * rr || d2 == 0.0 || dead[j] || ghost[j] > 0.0) {
                    continue;
                }
                if (bounce(g, i, j, dx, dy, rr, d2) && g.cfg.rockHits == Config.SPLIT) {
                    // After the bounce, so the fragments fly off the way it sent them.
                    if (size[i] < Rocks.SMALL) {
                        g.split(i);
                    }
                    if (size[j] < Rocks.SMALL) {
                        g.split(j);
                    }
                    if (dead[i]) {
                        break;
                    }
                }
            }
        }
    }

    // An elastic bounce of two touching rocks, if they are closing, and the overlap undone
    // either way. Returns whether they were closing.
    private function bounce(g as Game, i as Number, j as Number, dx as Float, dy as Float,
            rr as Float, d2 as Float) as Boolean {
        var w = g.w;
        var d = Math.sqrt(d2).toFloat();
        var nx = dx / d;
        var ny = dy / d;
        var ri = Rocks.RADIUS[w.asize[i]];
        var rj = Rocks.RADIUS[w.asize[j]];
        // Their inverse masses, as shares of the two's sum.
        var mi = rj * rj / (ri * ri + rj * rj);
        var mj = 1.0 - mi;
        var vn = (w.avx[j] - w.avx[i]) * nx + (w.avy[j] - w.avy[i]) * ny;
        if (vn < 0.0) {
            var p = -2 * vn;
            w.avx[i] -= p * mi * nx;
            w.avy[i] -= p * mi * ny;
            w.avx[j] += p * mj * nx;
            w.avy[j] += p * mj * ny;
            // The one place where energy is not conserved: the speeds' budget comes first.
            g.capRock(i);
            g.capRock(j);
        }
        var overlap = rr - d;
        w.ax[i] -= nx * overlap * mi;
        w.ay[i] -= ny * overlap * mi;
        w.ax[j] += nx * overlap * mj;
        w.ay[j] += ny * overlap * mj;
        return vn < 0.0;
    }

}
