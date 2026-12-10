import Toybox.Lang;


// The ship's own bullets can hit it (design/DESIGN.md, 9.5).
class SelfHit extends NoSelfHit {

    // A bullet starts inside the hull and the shield, so it counts only from this age.
    static const ARMED = 0.12;

    function initialize() {
        NoSelfHit.initialize();
    }

    function check(g as Game) as Void {
        var w = g.w;
        var shielded = g.shield.isActive();
        var rr = (shielded ? Physics.SHIELD_R : Physics.SHIP_R) + Physics.BULLET_R;
        for (var b = 0; b < w.bullets; b++) {
            if (w.blife[b] <= 0.0 || w.bage[b] < ARMED || !w.bulletHits(b, g.sx, g.sy, rr)) {
                continue;
            }
            w.blife[b] = 0.0;
            if (shielded) {
                w.burst(g.fx, w.bx[b], w.by[b], 3, 0.2, 0.3);
            } else if (g.invT <= 0.0) {
                g.killShip();
                return;
            }
        }
    }

}
