import Toybox.Lang;
import Toybox.Math;


// The shield (design/DESIGN.md, 10): up for a time when a contact is foreseen or both rotate
// buttons are pressed, then recharging, during which contact kills; or permanent.
class Shield extends NoShield {

    // How far ahead the auto trigger looks, in seconds. Longer than the longest frame, or a fast
    // contact could land between two frames before the shield is up.
    static const LOOKAHEAD = 0.2;
    // Inverse masses by size, the ship's being 1: a large rock does not budge.
    static const INVERSE_MASS = [0.0, 1.0, 4.0] as Array<Float>;

    function initialize() {
        NoShield.initialize();
    }

    function reset() as Void {
        phase = READY;
        left = 0.0;
        span = 0.0;
    }

    function isActive() as Boolean {
        return phase == ACTIVE;
    }

    function update(g as Game, dt as Float, count as Number) as Void {
        var cfg = g.cfg;
        if (!cfg.timedShield()) {
            phase = cfg.shield == Config.PERMANENT ? ACTIVE : READY;
            return;
        }
        if (phase != READY) {
            left -= dt;
            if (left <= 0.0) {
                if (phase == ACTIVE) {
                    phase = RECHARGING;
                    left = cfg.recharge.toFloat();
                    span = left;
                } else {
                    phase = READY;
                    left = 0.0;
                }
            }
        }
        if (phase == READY && cfg.shieldAuto && imminent(g, count)) {
            raise(g);
        }
    }

    private function raise(g as Game) as Void {
        phase = ACTIVE;
        left = g.cfg.shield.toFloat();
        span = left;
    }

    // Whether a rock, or with self-hit on an armed bullet, is about to touch the shield. Not a rock
    // shot in this frame, which stays in the arrays, marked dead, until w.compact().
    private function imminent(g as Game, count as Number) as Boolean {
        var w = g.w;
        for (var i = 0; i < count; i++) {
            if (w.adead[i]) {
                continue;
            }
            var t = Solver.contactTime(w.ax[i] - g.sx, w.ay[i] - g.sy, w.avx[i] - g.vx, w.avy[i] - g.vy,
                Physics.SHIELD_R + Rocks.RADIUS[w.asize[i]] * Rocks.HULL);
            if (t >= 0.0 && t < LOOKAHEAD) {
                return true;
            }
        }
        if (g.cfg.selfShoot) {
            for (var b = 0; b < w.bullets; b++) {
                if (w.blife[b] <= 0.0 || w.bage[b] < SelfHit.ARMED) {
                    continue;
                }
                var t = Solver.contactTime(w.bx[b] - g.sx, w.by[b] - g.sy, w.bvx[b] - g.vx, w.bvy[b] - g.vy,
                    Physics.SHIELD_R + Physics.BULLET_R);
                if (t >= 0.0 && t < LOOKAHEAD) {
                    return true;
                }
            }
        }
        return false;
    }

    function onChord(g as Game) as Boolean {
        if (!g.cfg.timedShield() || !g.cfg.shieldChord) {
            return false;
        }
        if (phase == READY) {
            raise(g);
        }
        return true;
    }

    // An elastic bounce along the line between the centres, then the overlap undone, each in
    // proportion to inverse mass (10.4, B.6).
    function collide(g as Game, count as Number) as Void {
        var w = g.w;
        // A ship that cannot move is rigid whatever the setting.
        var byMass = g.cfg.bounceByMass && g.cfg.canMove();
        var shipShare = byMass ? 1.0 : 0.0;
        for (var i = 0; i < count; i++) {
            if (w.adead[i]) {
                continue;
            }
            var dx = w.ax[i] - g.sx;
            var dy = w.ay[i] - g.sy;
            var rr = Physics.SHIELD_R + Rocks.RADIUS[w.asize[i]] * Rocks.HULL;
            var d2 = dx * dx + dy * dy;
            if (d2 >= rr * rr || d2 == 0.0) {
                continue;
            }
            var d = Math.sqrt(d2).toFloat();
            var nx = dx / d;
            var ny = dy / d;
            var rockShare = byMass ? INVERSE_MASS[w.asize[i]] : 1.0;
            var sum = rockShare + shipShare;
            var vn = (w.avx[i] - g.vx) * nx + (w.avy[i] - g.vy) * ny;
            if (vn < 0.0) {
                var j = -2 * vn / sum;
                w.avx[i] += j * rockShare * nx;
                w.avy[i] += j * rockShare * ny;
                g.vx -= j * shipShare * nx;
                g.vy -= j * shipShare * ny;
                g.capRock(i);
                g.capShip();
                w.burst(g.fx, g.sx + nx * Physics.SHIELD_R, g.sy + ny * Physics.SHIELD_R, 3, 0.2, 0.3);
            }
            var overlap = (rr - d) / sum;
            w.ax[i] += nx * overlap * rockShare;
            w.ay[i] += ny * overlap * rockShare;
            g.sx -= nx * overlap * shipShare;
            g.sy -= ny * overlap * shipShare;
        }
    }

}
