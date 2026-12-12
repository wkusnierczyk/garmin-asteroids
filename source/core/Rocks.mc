import Toybox.Lang;


// The rocks' sizes and the waves' arithmetic (design/DESIGN.md, 8). Distances are in units of the
// screen's radius, speeds in radii a second. A size is 0 large, 1 medium, 2 small.
module Rocks {

    const SMALL = 2;
    const RADIUS = [0.17, 0.10, 0.055] as Array<Float>;
    const SPEED_MIN = [0.10, 0.17, 0.26] as Array<Float>;
    const SPEED_MAX = [0.17, 0.27, 0.38] as Array<Float>;
    const POINTS = [20, 50, 100] as Array<Number>;

    // The ship's contact circle takes in this share of a rock's radius: roughly the average
    // outline, which forgives near misses at the spikes (9.1).
    const HULL = 0.9;

    // Seconds a fragment passes through other rocks, since siblings start overlapping (9.4).
    const GHOST = 0.4;

    const SPEED_STEP = 0.1;
    // How fast the waves may get before the ship and a small rock could pass through each other
    // in one clamped frame (7.4, 8.3): ((SHIP_R + 0.055) / DT_CLAMP - VMAX - 0.03) / 0.38.
    const SPEED_CAP = 1.3684211;

    // The most large rocks a wave brings: eight come to at most 32 small ones, the pool's bound (5.3).
    const WAVE_MAX = 8;

    // A wave brings one large rock more than the last, from one, up to the cap the watch's own frames
    // set (8.3, 8.4), which is never above WAVE_MAX.
    function waveSize(wave as Number, cap as Number) as Number {
        return wave < cap ? wave : cap;
    }

    // The speeds' multiplier in a wave. ramped is the difficulty "more and faster".
    function speedMul(wave as Number, ramped as Boolean) as Float {
        if (!ramped) {
            return 1.0;
        }
        var mul = 1.0 + SPEED_STEP * (wave - 1);
        return mul < SPEED_CAP ? mul : SPEED_CAP;
    }

}


// A rock's outline: 11 vertices, each at a share of the radius drawn from the rock's seed, so no
// two rocks are alike and none is stored (8.2).
module Outline {

    const VERTICES = 11;
    const LOW = 0.72;
    const SPREAD = 0.33;

    // The vertices' directions, unrotated.
    var DX as Array<Float> = Sines.table(VERTICES, 0.0);
    var DY as Array<Float> = Sines.table(VERTICES, -Sines.TWO_PI / 4);

    // The seed's next state, and the share of the radius a state stands for.
    function next(state as Number) as Number {
        return state * 1664525 + 1013904223;
    }

    function share(state as Number) as Float {
        return LOW + ((state >> 16) & 0xFF) * (SPREAD / 255.0);
    }

}
