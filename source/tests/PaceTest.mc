import Toybox.Lang;
import Toybox.Test;


// The cap the watch's own frames set on the waves (design/DESIGN.md, 8.4), fed fixed figures: no
// test reads a clock.
(:test)
class PaceTest {

    (:test)
    static function aWavesFigureSetsTheNextCap(logger as Test.Logger) as Boolean {
        Check.equal(Pace.nextCap(8, 3, 60), 8, "under: the curve goes on");
        Check.equal(Pace.nextCap(8, 3, 90), 8, "at the bound is under");
        Check.equal(Pace.nextCap(8, 5, 95), 5, "over: no more than this wave");
        Check.equal(Pace.nextCap(8, 5, 100), 5, "at the clamp still holds");
        Check.equal(Pace.nextCap(8, 5, 105), 4, "far over: one fewer");
        Check.equal(Pace.nextCap(2, 1, 200), 1, "never below one");
        Check.equal(Pace.nextCap(5, 5, 85), 6, "under after a hold: one more");
        Check.equal(Pace.nextCap(5, 2, 85), 5, "under a cap it did not reach: the cap stays");
        Check.equal(Pace.nextCap(8, 8, 50), 8, "never above eight");
        return true;
    }

    (:test)
    static function thePercentileReadsTheBucketsTop(logger as Test.Logger) as Boolean {
        var p = new Pace();
        p.start(3);
        Check.equal(p.percentile95(), -1, "no frames");
        feed(p, 19, 60);
        Check.equal(p.percentile95(), -1, "too few");
        feed(p, 71, 60);
        feed(p, 10, 93);
        Check.equal(p.percentile95(), 95, "10 % at 93 ms");
        p.start(3);
        feed(p, 96, 50);
        feed(p, 4, 400);
        Check.equal(p.percentile95(), 50, "4 % of long frames do not count");
        p.start(3);
        feed(p, 30, 51);
        Check.equal(p.percentile95(), 55, "51 ms is within 55");
        p.start(3);
        feed(p, 30, 900);
        Check.equal(p.percentile95(), 200, "the last bucket");
        return true;
    }

    // Waves played with fixed figures: they grow while the frames keep up, hold when over the bound,
    // shrink when over the clamp, and a new game starts without a cap.
    (:test)
    static function theWavesFollowTheFigures(logger as Test.Logger) as Boolean {
        var g = new Game(5);
        g.configure(new Config());
        // The title screen's frames are not play.
        for (var i = 0; i < 40; i++) {
            g.timed(500);
        }
        Check.equal(g.pace.percentile95(), -1, "the title's frames");
        g.newGame();
        Check.run(g, 11, 0.05);
        Check.equal(g.w.rocks, 1, "wave 1");
        wave(g, 60, 2, "wave 2, under");
        // Frames with the field clear, between the waves, are not the wave's.
        g.w.rocks = 0;
        for (var i = 0; i < 40; i++) {
            g.timed(500);
        }
        Check.run(g, 25, 0.05);
        Check.equal(g.w.rocks, 3, "wave 3, the gap left out");
        wave(g, 95, 3, "wave 4, over: held");
        Check.equal(g.pace.cap, 3, "the cap");
        Check.equal(g.pace.last, 95, "its figure");
        g.restartWave();
        Check.equal(g.wave, 4, "restarted");
        Check.equal(g.w.rocks, 3, "a restart keeps the count");
        wave(g, 150, 2, "wave 5, far over: one fewer");
        wave(g, 60, 3, "wave 6, under: one more");
        wave(g, 60, 4, "wave 7, under");
        g.newGame();
        Check.equal(g.pace.cap, Rocks.WAVE_MAX, "a new game has no cap");
        Check.equal(g.pace.last, -1, "nor a figure");
        Check.run(g, 11, 0.05);
        Check.equal(g.w.rocks, 1, "wave 1 again");
        return true;
    }

    // A wave whose frames all took ms, then the field clear: the next wave has rocks large rocks.
    private static function wave(g as Game, ms as Number, rocks as Number, what as String) as Void {
        for (var i = 0; i < 40; i++) {
            g.timed(ms);
        }
        g.w.rocks = 0;
        Check.run(g, 25, 0.05);
        Check.equal(g.w.rocks, rocks, what);
    }

    private static function feed(p as Pace, frames as Number, ms as Number) as Void {
        for (var i = 0; i < frames; i++) {
            p.frame(ms);
        }
    }

}
