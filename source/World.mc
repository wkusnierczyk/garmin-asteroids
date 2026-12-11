import Toybox.Lang;


// Everything that moves but the ship: rocks, bullets and particles, in pools of parallel arrays
// made once, with a live count each, so that playing never allocates (design/DESIGN.md, 4.1, 5.3).
// Positions have their origin at the screen's centre, the radius as the unit, y down.
class World {

    // At most 32 rocks are live: a wave has at most 8 large ones, each of which can come to 4
    // small. The fragments born in a frame sit past the live ones until compact(), while the
    // rocks they come from still hold their places, so there are up to 16 more.
    static const ROCK_SLOTS = 48;
    static const BULLETS = 4;
    static const PARTICLES = 48;

    var rocks as Number = 0;
    var ax as Array<Float> = floats(ROCK_SLOTS);
    var ay as Array<Float> = floats(ROCK_SLOTS);
    var avx as Array<Float> = floats(ROCK_SLOTS);
    var avy as Array<Float> = floats(ROCK_SLOTS);
    var arot as Array<Float> = floats(ROCK_SLOTS);
    var aspin as Array<Float> = floats(ROCK_SLOTS);
    var aghost as Array<Float> = floats(ROCK_SLOTS);
    var asize as Array<Number> = numbers(ROCK_SLOTS);
    var aseed as Array<Number> = numbers(ROCK_SLOTS);
    var adead as Array<Boolean> = flags(ROCK_SLOTS);

    var bullets as Number = 0;
    var bx as Array<Float> = floats(BULLETS);
    var by as Array<Float> = floats(BULLETS);
    // The position a frame earlier, for the swept tests.
    var bpx as Array<Float> = floats(BULLETS);
    var bpy as Array<Float> = floats(BULLETS);
    var bvx as Array<Float> = floats(BULLETS);
    var bvy as Array<Float> = floats(BULLETS);
    var blife as Array<Float> = floats(BULLETS);
    var bage as Array<Float> = floats(BULLETS);
    // Wrapped this frame, so its path spans the screen and only its position counts.
    var bwrapped as Array<Boolean> = flags(BULLETS);

    var particles as Number = 0;
    var px as Array<Float> = floats(PARTICLES);
    var py as Array<Float> = floats(PARTICLES);
    var pvx as Array<Float> = floats(PARTICLES);
    var pvy as Array<Float> = floats(PARTICLES);
    var plife as Array<Float> = floats(PARTICLES);
    var pmax as Array<Float> = floats(PARTICLES);

    function initialize() {
    }

    function clear() as Void {
        rocks = 0;
        bullets = 0;
        particles = 0;
    }

    function addRock(rng as Rng, size as Number, x as Float, y as Float, vx as Float, vy as Float, ghost as Float) as Void {
        var i = rocks;
        if (i >= ROCK_SLOTS) {
            return;
        }
        ax[i] = x;
        ay[i] = y;
        avx[i] = vx;
        avy[i] = vy;
        asize[i] = size;
        aseed[i] = rng.draw();
        arot[i] = rng.between(0.0, 6.283);
        aspin[i] = rng.between(-1.0, 1.0);
        aghost[i] = ghost;
        adead[i] = false;
        rocks = i + 1;
    }

    function addBullet(x as Float, y as Float, vx as Float, vy as Float, life as Float) as Void {
        var i = bullets;
        bx[i] = x;
        by[i] = y;
        bpx[i] = x;
        bpy[i] = y;
        bvx[i] = vx;
        bvy[i] = vy;
        blife[i] = life;
        bage[i] = 0.0;
        bwrapped[i] = false;
        bullets = i + 1;
    }

    // count particles from a point, in every direction. Those the pool has no room for are
    // left out.
    function burst(fx as Rng, x as Float, y as Float, count as Number, speed as Float, life as Float) as Void {
        var sin = Trig.SIN;
        for (var k = 0; k < count && particles < PARTICLES; k++) {
            var i = particles;
            var a = (fx.draw() >> 16) & Trig.MASK;
            var v = fx.between(0.2, 1.0) * speed;
            px[i] = x;
            py[i] = y;
            pvx[i] = sin[a] * v;
            pvy[i] = -sin[(a + Trig.QUARTER) & Trig.MASK] * v;
            plife[i] = fx.between(life * 0.5, life);
            pmax[i] = life;
            particles = i + 1;
        }
    }

    function moveRocks(dt as Float) as Void {
        var radius = Rocks.RADIUS;
        for (var i = 0; i < rocks; i++) {
            var x = ax[i] + avx[i] * dt;
            var y = ay[i] + avy[i] * dt;
            var d2 = x * x + y * y;
            // Past the rim at all, before the call: most are not.
            if (d2 > 1.0) {
                var k = Physics.wrapFactor(d2, radius[asize[i]]);
                x *= k;
                y *= k;
            }
            ax[i] = x;
            ay[i] = y;
            arot[i] += aspin[i] * dt;
            if (aghost[i] > 0.0) {
                aghost[i] -= dt;
            }
        }
    }

    function moveBullets(dt as Float) as Void {
        for (var i = 0; i < bullets; i++) {
            bpx[i] = bx[i];
            bpy[i] = by[i];
            var x = bx[i] + bvx[i] * dt;
            var y = by[i] + bvy[i] * dt;
            var k = Physics.wrapFactor(x * x + y * y, 0.0);
            bx[i] = x * k;
            by[i] = y * k;
            bwrapped[i] = k < 0.0;
            blife[i] -= dt;
            bage[i] += dt;
        }
    }

    function moveParticles(dt as Float) as Void {
        var n = 0;
        for (var i = 0; i < particles; i++) {
            var life = plife[i] - dt;
            if (life <= 0.0) {
                continue;
            }
            px[n] = px[i] + pvx[i] * dt;
            py[n] = py[i] + pvy[i] * dt;
            pvx[n] = pvx[i];
            pvy[n] = pvy[i];
            plife[n] = life;
            pmax[n] = pmax[i];
            n++;
        }
        particles = n;
    }

    // Drops the dead rocks and the spent bullets, the rest in their order.
    function compact() as Void {
        var n = 0;
        for (var i = 0; i < rocks; i++) {
            if (adead[i]) {
                continue;
            }
            if (n != i) {
                ax[n] = ax[i];
                ay[n] = ay[i];
                avx[n] = avx[i];
                avy[n] = avy[i];
                arot[n] = arot[i];
                aspin[n] = aspin[i];
                aghost[n] = aghost[i];
                asize[n] = asize[i];
                aseed[n] = aseed[i];
                adead[n] = false;
            }
            n++;
        }
        rocks = n;
        n = 0;
        for (var i = 0; i < bullets; i++) {
            if (blife[i] <= 0.0) {
                continue;
            }
            if (n != i) {
                bx[n] = bx[i];
                by[n] = by[i];
                bpx[n] = bpx[i];
                bpy[n] = bpy[i];
                bvx[n] = bvx[i];
                bvy[n] = bvy[i];
                blife[n] = blife[i];
                bage[n] = bage[i];
                bwrapped[n] = bwrapped[i];
            }
            n++;
        }
        bullets = n;
    }

    // Whether bullet b touches a circle of radius rr at (x, y) this frame: along its path, or at
    // its position alone on the frame it wraps (9.2).
    function bulletHits(b as Number, x as Float, y as Float, rr as Float) as Boolean {
        if (bwrapped[b]) {
            var dx = bx[b] - x;
            var dy = by[b] - y;
            return dx * dx + dy * dy < rr * rr;
        }
        return Physics.segHit(bpx[b], bpy[b], bx[b], by[b], x, y, rr);
    }

    static function floats(count as Number) as Array<Float> {
        var a = new [count] as Array<Float>;
        for (var i = 0; i < count; i++) {
            a[i] = 0.0;
        }
        return a;
    }

    static function numbers(count as Number) as Array<Number> {
        var a = new [count] as Array<Number>;
        for (var i = 0; i < count; i++) {
            a[i] = 0;
        }
        return a;
    }

    static function flags(count as Number) as Array<Boolean> {
        var a = new [count] as Array<Boolean>;
        for (var i = 0; i < count; i++) {
            a[i] = false;
        }
        return a;
    }

}
