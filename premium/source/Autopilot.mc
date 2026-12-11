import Toybox.Lang;
import Toybox.Math;


// The three assists (design/DESIGN.md, 13): aim, shoot, and kick out of the way. Each steps
// aside while the player steers.
class Autopilot extends NoAutopilot {

    static const AIM_HORIZON = 2.5;
    static const AIM_MARGIN = 0.03;
    static const ESCAPE_HORIZON = 0.9;
    static const ESCAPE_MARGIN = 0.02;
    static const ESCAPE_INTERVAL = 0.35;
    // A kick must widen the gap by this much.
    static const ESCAPE_GAIN = 0.01;
    static const MISS_HORIZON = 2.0;
    // A bullet that passes within this share of a rock's radius counts as a hit.
    static const SURE = 0.85;

    private var _lastShot as Float = -9.0;
    private var _lastKick as Float = -9.0;
    private var _turnAcc as Float = 0.0;

    function initialize() {
        NoAutopilot.initialize();
    }

    function reset() as Void {
        _lastShot = -9.0;
        _lastKick = -9.0;
        _turnAcc = 0.0;
    }

    function step(g as Game, dt as Float, turn as Number) as Void {
        var cfg = g.cfg;
        if (turn != 0 || (cfg.tilt && g.motion.turnRate(g.headings.count) != 0.0)) {
            return;
        }
        if (cfg.autoRotate) {
            aim(g, dt);
        }
        if (cfg.autoShoot) {
            shoot(g);
        }
        if (cfg.autoThrust && cfg.canMove()) {
            escape(g);
        }
    }

    // The rock whose contact with the hull comes first within the horizon, or -1.
    private function threat(g as Game, horizon as Float, margin as Float) as Number {
        var w = g.w;
        var found = -1;
        var soonest = horizon;
        for (var i = 0; i < w.rocks; i++) {
            var t = Solver.contactTime(w.ax[i] - g.sx, w.ay[i] - g.sy, w.avx[i] - g.vx, w.avy[i] - g.vy,
                Physics.SHIP_R + Rocks.RADIUS[w.asize[i]] * Rocks.HULL + margin);
            if (t >= 0.0 && t < soonest) {
                soonest = t;
                found = i;
            }
        }
        return found;
    }

    // Turns toward where a shot would meet the nearest threat, as fast as a held button would.
    private function aim(g as Game, dt as Float) as Void {
        var i = threat(g, AIM_HORIZON, AIM_MARGIN);
        if (i < 0) {
            _turnAcc = 0.0;
            return;
        }
        var w = g.w;
        var px = w.ax[i] - g.sx;
        var py = w.ay[i] - g.sy;
        var ux = w.avx[i] - g.vx;
        var uy = w.avy[i] - g.vy;
        var t = Solver.interceptTime(px, py, ux, uy, Physics.BULLET_V);
        if (t <= 0.0) {
            _turnAcc = 0.0;
            return;
        }
        var count = g.headings.count;
        var diff = g.headings.wrap(Solver.stepToward(px + ux * t, py + uy * t, count) - g.h);
        if (diff > count / 2) {
            diff -= count;
        }
        if (diff == 0) {
            _turnAcc = 0.0;
            return;
        }
        _turnAcc += count / 2 * dt;
        while (_turnAcc >= 1.0 && diff != 0) {
            var one = diff > 0 ? 1 : -1;
            g.rotate(one);
            diff -= one;
            _turnAcc -= 1.0;
        }
    }

    // Fires if a shot along the heading will hit a rock that no bullet in flight will.
    private function shoot(g as Game) as Void {
        if (g.t - _lastShot < Game.AUTOFIRE || g.w.bullets >= World.BULLETS) {
            return;
        }
        var w = g.w;
        var dx = g.headings.dx[g.h];
        var dy = g.headings.dy[g.h];
        var x = g.sx + dx * Physics.NOSE;
        var y = g.sy + dy * Physics.NOSE;
        var vx = dx * Physics.BULLET_V + g.vx;
        var vy = dy * Physics.BULLET_V + g.vy;
        var life = g.cfg.range / Physics.BULLET_V;
        for (var i = 0; i < w.rocks; i++) {
            if (willHit(w, i, x, y, vx, vy, life) && !covered(w, i)) {
                if (g.fire(Game.MIN_SHOT)) {
                    _lastShot = g.t;
                }
                return;
            }
        }
    }

    private function covered(w as World, i as Number) as Boolean {
        for (var b = 0; b < w.bullets; b++) {
            if (willHit(w, i, w.bx[b], w.by[b], w.bvx[b], w.bvy[b], w.blife[b])) {
                return true;
            }
        }
        return false;
    }

    // Whether a bullet with so long to live passes through rock i (B.3).
    private function willHit(w as World, i as Number, x as Float, y as Float, vx as Float, vy as Float,
            life as Float) as Boolean {
        var r = Rocks.RADIUS[w.asize[i]] * SURE + Physics.BULLET_R;
        return Solver.nearest2(w.ax[i] - x, w.ay[i] - y, w.avx[i] - vx, w.avy[i] - vy, life) < r * r;
    }

    // Kicks if that widens the gap to the nearest threat. The ship can only kick forward, so
    // that is the whole decision.
    private function escape(g as Game) as Void {
        if (g.shield.isActive() || g.t - _lastKick <= ESCAPE_INTERVAL) {
            return;
        }
        var i = threat(g, ESCAPE_HORIZON, ESCAPE_MARGIN);
        if (i < 0) {
            return;
        }
        var before = missDistance(g, i, 0.0);
        if (missDistance(g, i, Physics.KICK) > before + ESCAPE_GAIN) {
            g.kick();
            g.autoKick = true;
            _lastKick = g.t;
        }
    }

    // The gap left between the hull and rock i at their closest over the next seconds, if the
    // ship gained so much speed along its heading (B.5).
    private function missDistance(g as Game, i as Number, kick as Float) as Float {
        var w = g.w;
        var d2 = Solver.nearest2(w.ax[i] - g.sx, w.ay[i] - g.sy,
            w.avx[i] - g.vx - kick * g.headings.dx[g.h],
            w.avy[i] - g.vy - kick * g.headings.dy[g.h], MISS_HORIZON);
        return Math.sqrt(d2).toFloat() - Physics.SHIP_R - Rocks.RADIUS[w.asize[i]] * Rocks.HULL;
    }

}
