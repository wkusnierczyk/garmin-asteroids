import Toybox.Lang;
import Toybox.Test;


// Plays the scripted games of tools/make-golden.py and compares them with what the browser
// simulator did (design/DESIGN.md, 18.2).
(:test)
module GoldenPlay {

    // The generator's actions, in its order.
    const TURN = 0;
    const KICK = 1;
    const FIRE = 2;
    const HOLD = 3;
    const TILT = 4;

    // The frames' lengths, in turn, and how often the ship and then the rocks are compared.
    const DTS = [0.0503, 0.0517, 0.0611, 0.0489, 0.0987, 0.0531, 0.0693] as Array<Float>;
    const EVERY = 25;
    const ROCKS_EVERY = 100;
    const COUNTS = 8;
    const SHIP = 5;
    const ROCK = 5;

    // The simulator counts in doubles and the watch in floats, and every bounce widens the
    // difference. A hundredth of the hull's radius is a tenth of a pixel.
    const WITHIN = 0.0006;

    function run(name as String, g as Game, seed as Number, frames as Number, script as Array<Number>,
            counts as Array<Number>, ship as Array<Float>, rocks as Array<Float>,
            wrist as Wrist) as Void {
        g.newGame();
        g.rng = new Rng(seed);
        var next = 0;
        var row = 0;
        var rock = 0;
        for (var f = 0; f < frames; f++) {
            while (next < script.size() && script[next] == f) {
                var a = script[next + 2];
                switch (script[next + 1]) {
                    case TURN: g.rotate(a); break;
                    case KICK: if (g.state == Game.PLAY) { g.kick(); } break;
                    case FIRE: g.fire(Game.MIN_SHOT); break;
                    case HOLD:
                        // Held as on DOWN or BACK, which keep turning (6.3).
                        g.heldLeft = (a & 1) != 0;
                        g.heldRight = (a & 2) != 0;
                        g.holdsLeft = g.heldLeft;
                        g.holdsRight = g.heldRight;
                        g.heldFire = (a & 4) != 0;
                        break;
                    case TILT:
                        wrist.hold(g, a.toFloat(), script[next + 3].toFloat());
                        break;
                    default: g.restartWave(); break;
                }
                next += 4;
            }
            g.update(DTS[f % DTS.size()]);
            if ((f + 1) % EVERY == 0) {
                var at = name + ", frame " + (f + 1) + ", ";
                var got = [g.state, g.score, g.lives, g.wave, g.h, g.shield.phase, g.w.rocks, g.w.bullets];
                var what = ["state", "score", "lives", "wave", "heading", "shield", "rocks", "bullets"];
                for (var i = 0; i < COUNTS; i++) {
                    Check.equal(got[i], counts[row * COUNTS + i], at + what[i]);
                }
                var place = [g.sx, g.sy, g.vx, g.vy, g.shield.left];
                for (var i = 0; i < SHIP; i++) {
                    Check.near(place[i], ship[row * SHIP + i], WITHIN, at + "ship " + i);
                }
                row++;
            }
            if ((f + 1) % ROCKS_EVERY == 0) {
                for (var i = 0; i < g.w.rocks; i++) {
                    var at = name + ", frame " + (f + 1) + ", rock " + i + " ";
                    Check.equal(g.w.asize[i], rocks[rock].toNumber(), at + "size");
                    Check.near(g.w.ax[i], rocks[rock + 1], WITHIN, at + "x");
                    Check.near(g.w.ay[i], rocks[rock + 2], WITHIN, at + "y");
                    Check.near(g.w.avx[i], rocks[rock + 3], WITHIN, at + "vx");
                    Check.near(g.w.avy[i], rocks[rock + 4], WITHIN, at + "vy");
                    rock += ROCK;
                }
            }
        }
        Check.equal(row * COUNTS, counts.size(), name + ": rows compared");
        Check.equal(rock, rocks.size(), name + ": rocks compared");
    }

}


// How a script tilts the watch. Lite's cannot be.
(:test)
class Wrist {

    function initialize() {
    }

    function hold(g as Game, roll as Float, pitch as Float) as Void {
    }

}


(:test)
function theGameMatchesTheSimulator(logger as Test.Logger) as Boolean {
    for (var n = 0; n < Golden.COUNT; n++) {
        var g = Check.emptyGame(Golden.config(n));
        GoldenPlay.run("Lite " + n, g, Golden.seed(n), Golden.frames(n), Golden.script(n),
            Golden.counts(n), Golden.ship(n), Golden.rocks(n), new Wrist());
    }
    return true;
}
