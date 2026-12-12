import Toybox.Lang;
import Toybox.Test;


// The cap the watch's own frames set on the waves (design/DESIGN.md, 8.4), fed fixed figures: no
// test reads a clock.
(:test)
class PaceTest {

    (:test)
    static function aWavesFigureSetsTheNextCap(logger as Test.Logger) as Boolean {
        Check.equal(Pace.nextCap(8, 3, 0), 8, "under: the curve goes on");
        Check.equal(Pace.nextCap(8, 3, 20), 8, "2 % is under");
        Check.equal(Pace.nextCap(8, 5, 21), 5, "over 2 %: no more than this wave");
        Check.equal(Pace.nextCap(8, 5, 50), 5, "5 % still holds");
        Check.equal(Pace.nextCap(8, 5, 51), 4, "over 5 %: one fewer");
        Check.equal(Pace.nextCap(2, 1, 500), 1, "never below one");
        Check.equal(Pace.nextCap(5, 5, 10), 6, "under after a hold: one more");
        Check.equal(Pace.nextCap(5, 2, 10), 5, "under a cap it did not reach: the cap stays");
        Check.equal(Pace.nextCap(8, 8, 0), 8, "never above eight");
        return true;
    }

    (:test)
    static function theClampIsPhysics(logger as Test.Logger) as Boolean {
        Check.equal(Pace.CLAMP, (Physics.DT_CLAMP * 1000.0 + 0.5).toNumber(), "DT_CLAMP in ms");
        return true;
    }

    // The time lost, per mille, from the buckets' middles: 57 ms counts as 58, 103 as 103, 150 as 148,
    // and anything over 200 ms as 200.
    (:test)
    static function theTimeTheClampLoses(logger as Test.Logger) as Boolean {
        var p = new Pace();
        p.start(3);
        Check.equal(p.lost(), -1, "no frames");
        feed(p, 19, 60);
        Check.equal(p.lost(), -1, "too few");
        feed(p, 1, 60);
        Check.equal(p.lost(), 0, "within the clamp");
        // A few slow frames among many, as from the timer or the backlight: under, no hold.
        p.start(3);
        feed(p, 200, 57);
        feed(p, 3, 150);
        Check.equal(p.lost(), 11, "3 frames of 150 ms in 200 of 57");
        Check.equal(Pace.nextCap(8, 3, p.lost()), 8, "they do not hold the waves");
        p.start(3);
        feed(p, 30, 103);
        Check.equal(p.lost(), 29, "every frame 3 ms over");
        p.start(3);
        feed(p, 30, 900);
        Check.equal(p.lost(), 500, "the last bucket counts as 200 ms");
        Test.assertMessage(Pace.percent(29).equals("2.9 %"), "as text");
        Test.assertMessage(Pace.percent(-1).equals("-"), "no figure");
        return true;
    }

    // Waves played with fixed figures: they grow while the frames keep up, hold when the clamp loses
    // over 2 % of a wave's time, shrink over 5 %, and a new game starts without a cap.
    (:test)
    static function theWavesFollowTheFigures(logger as Test.Logger) as Boolean {
        var g = new Game(5);
        g.configure(new Config());
        // The title screen's frames are not play.
        for (var i = 0; i < 40; i++) {
            g.timed(500);
        }
        Check.equal(g.pace.lost(), -1, "the title's frames");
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
        wave(g, 103, 3, "wave 4, over 2 %: held");
        Check.equal(g.pace.cap, 3, "the cap");
        Check.equal(g.pace.last, 29, "its figure");
        g.restartWave();
        Check.equal(g.wave, 4, "restarted");
        Check.equal(g.w.rocks, 3, "a restart keeps the count");
        wave(g, 150, 2, "wave 5, over 5 %: one fewer");
        wave(g, 60, 3, "wave 6, under: one more");
        wave(g, 60, 4, "wave 7, under");
        g.newGame();
        Check.equal(g.pace.cap, Rocks.WAVE_MAX, "a new game has no cap");
        Check.equal(g.pace.last, -1, "nor a figure");
        Check.run(g, 11, 0.05);
        Check.equal(g.w.rocks, 1, "wave 1 again");
        return true;
    }

    // Rocks switched off and on in a wave: the wave cut short decides nothing.
    (:test)
    static function rocksOffAndOnMeasureAfresh(logger as Test.Logger) as Boolean {
        var g = new Game(5);
        g.configure(new Config());
        g.newGame();
        Check.run(g, 11, 0.05);
        Check.equal(g.w.rocks, 1, "wave 1");
        for (var i = 0; i < 40; i++) {
            g.timed(150);
        }
        var off = new Config();
        off.rocks = false;
        g.configure(off);
        g.configure(new Config());
        Check.run(g, 11, 0.05);
        Check.equal(g.wave, 2, "the next wave");
        Check.equal(g.w.rocks, 2, "on the curve");
        Check.equal(g.pace.cap, Rocks.WAVE_MAX, "no cap");
        Check.equal(g.pace.last, -1, "no figure");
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
