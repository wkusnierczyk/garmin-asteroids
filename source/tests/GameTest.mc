import Toybox.Lang;
import Toybox.Test;


// The game both editions share, played by Lite's settings.
(:test)
class GameTest {

    (:test)
    static function aNewGameStartsAWaveAfterHalfASecond(logger as Test.Logger) as Boolean {
        var g = new Game(7);
        g.configure(new Config());
        g.newGame();
        Check.equal(g.lives, 3, "lives");
        Check.run(g, 9, 0.05);
        Check.equal(g.w.rocks, 0, "rocks before");
        Check.run(g, 2, 0.05);
        Check.equal(g.wave, 1, "wave");
        Check.equal(g.w.rocks, 3, "rocks");
        return true;
    }

    (:test)
    static function aKickIsCappedAndDragStopsTheShip(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        g.kick();
        Check.near(g.vy, -0.18, Check.CLOSE, "one kick");
        for (var i = 0; i < 5; i++) {
            g.kick();
        }
        Check.near(g.vy, -0.6, Check.CLOSE, "the cap");
        Check.run(g, 200, 0.05);
        Check.near(g.vy, 0.0, 0.0, "stopped");
        return true;
    }

    // A kick undone gives back the exact velocity, even one the cap cut short.
    (:test)
    static function anUndoneKickLeavesNoTrace(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        g.vx = 0.5;
        g.vy = -0.2;
        g.h = 5;
        g.kickToUndo();
        g.undoKick();
        Check.near(g.vx, 0.5, 0.000001, "x");
        Check.near(g.vy, -0.2, 0.000001, "y");
        return true;
    }

    // Without drag, a kick back that leaves less than half a kick stops the ship.
    (:test)
    static function newtonianDeadband(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.tau = 0.0;
        var g = Check.emptyGame(cfg);
        g.h = 1;
        g.kick();
        g.h = 16;
        g.kick();
        Check.near(g.vx, 0.0, 0.0, "x");
        Check.near(g.vy, 0.0, 0.0, "y");
        return true;
    }

    (:test)
    static function atMostFourBullets(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        for (var i = 0; i < 6; i++) {
            g.update(0.1);
            Test.assert(g.fire(Game.MIN_SHOT) == (i < 4));
        }
        Check.equal(g.w.bullets, 4, "bullets");
        return true;
    }

    (:test)
    static function bulletsLiveForTheirRange(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        g.fire(0.0);
        Check.run(g, 23, 0.05);
        Check.equal(g.w.bullets, 1, "1.15 s");
        Check.run(g, 1, 0.05);
        Check.equal(g.w.bullets, 0, "1.2 s");
        return true;
    }

    // Large into two medium, worth 20; medium into two small, 50; small into nothing, 100.
    (:test)
    static function rocksSplitAndScore(logger as Test.Logger) as Boolean {
        var points = [20, 50, 100];
        var pieces = [2, 2, 0];
        for (var size = 0; size < 3; size++) {
            var g = Check.emptyGame(new Config());
            Check.rock(g, size, 0.0, -0.5, 0.0, 0.0);
            g.fire(0.0);
            Check.run(g, 12, 0.05);
            Check.equal(g.score, points[size], "score for size " + size);
            Check.equal(g.w.rocks, pieces[size], "pieces of size " + size);
            for (var i = 0; i < g.w.rocks; i++) {
                Check.equal(g.w.asize[i], size + 1, "a piece's size");
            }
        }
        return true;
    }

    // A bullet crosses a small rock in less than a frame: only the swept test sees it.
    (:test)
    static function aFastBulletCannotSkipASmallRock(logger as Test.Logger) as Boolean {
        for (var i = 0; i < 20; i++) {
            var g = Check.emptyGame(new Config());
            Check.rock(g, 2, 0.0, -0.3 - i * 0.01, 0.0, 0.0);
            g.vy = -0.6;
            g.fire(0.0);
            g.vy = 0.0;
            Check.run(g, 8, 0.1);
            Check.equal(g.score, 100, "rock " + i);
        }
        return true;
    }

    (:test)
    static function contactKillsAndTheShipComesBack(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        Check.rock(g, 2, 0.0, -0.3, 0.0, 0.38);
        Check.run(g, 20, 0.05);
        Check.equal(g.state, Game.DYING, "state");
        Check.equal(g.lives, 2, "lives");
        Check.equal(g.score, 0, "no points for a crash");
        Check.run(g, 20, 0.1);
        Check.equal(g.state, Game.PLAY, "back");
        Test.assert(g.invT > 0.0);
        return true;
    }

    (:test)
    static function theThirdLifeEndsTheGame(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        g.best = 1000000;
        g.lives = 1;
        Check.rock(g, 2, 0.0, 0.0, 0.0, 0.0);
        Check.run(g, 20, 0.1);
        Check.equal(g.state, Game.OVER, "state");
        return true;
    }

    // Restarting, or leaving, keeps a record as losing does.
    (:test)
    static function aRecordOutlivesItsGame(logger as Test.Logger) as Boolean {
        var was = HighScore.load();
        var g = Check.emptyGame(new Config());
        g.best = 100;
        g.score = 90;
        g.newGame();
        Check.equal(g.best, 100, "no record");
        g.score = 130;
        g.newGame();
        Check.equal(g.best, 130, "a record");
        Check.equal(HighScore.load(), 130, "stored");
        Check.equal(g.score, 0, "the new game's score");
        HighScore.save(was);
        return true;
    }

    // A reset starts the best over all games again from the game in progress, whose score is the
    // best at once and raises it as it grows; it never resets that game (14, owner).
    (:test)
    static function aResetKeepsTheGameInProgress(logger as Test.Logger) as Boolean {
        var was = HighScore.load();
        try {
            var g = Check.emptyGame(new Config());
            g.best = 100;
            g.score = 90;
            g.resetBest();
            Check.equal(g.best, 90, "the game's score is the best");
            Check.equal(HighScore.load(), 90, "stored");
            g.score = 120;
            Check.equal(g.record(), 120, "raised as the game goes on");
            g.keepBest();
            Check.equal(g.best, 120, "and when it ends");
            Check.equal(HighScore.load(), 120, "stored");
            g.newGame();
            g.score = 50;
            g.newGame();
            Check.equal(g.best, 120, "a lower game leaves it");
            g.score = 0;
            g.resetBest();
            Check.equal(g.best, 0, "0 when the game has none yet");
        } finally {
            HighScore.save(was);
        }
        return true;
    }

    // With no game in progress, on the title or game-over screen, a reset makes the best 0: the game
    // over is counted once, as it ends, and does not come back as the best (14, #46).
    (:test)
    static function aResetWithNoGameIsZero(logger as Test.Logger) as Boolean {
        var was = HighScore.load();
        try {
            var g = Check.emptyGame(new Config());
            g.best = 100;
            g.score = 130;
            g.lives = 1;
            Check.rock(g, 2, 0.0, 0.0, 0.0, 0.0);
            Check.run(g, 20, 0.1);
            Check.equal(g.state, Game.OVER, "over");
            Check.equal(g.best, 130, "counted as it ended");
            g.resetBest();
            Check.equal(g.best, 0, "0, not the game over's score");
            Check.equal(HighScore.load(), 0, "stored");
            Check.equal(g.record(), 0, "the record shows it");
            g.keepBest();
            Check.equal(g.best, 0, "the game over is not counted again");
            g.newGame();
            Check.equal(g.best, 0, "nor when the next game starts");
            g.score = 40;
            Check.equal(g.record(), 40, "the next game raises it");
            g.state = Game.TITLE;
            g.best = 40;
            g.resetBest();
            Check.equal(g.best, 0, "from the title screen too");
        } finally {
            HighScore.save(was);
        }
        return true;
    }

    // Every rock of the largest wave shot to pieces at once: the live ones never pass 32, and the
    // pool holds them and their parents.
    (:test)
    static function thePoolHoldsTheWorstWave(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(new Config());
        for (var i = 0; i < 8; i++) {
            Check.rock(g, 0, 0.1 * i, 0.5, 0.1, 0.0);
        }
        for (var size = 0; size < 2; size++) {
            var count = g.w.rocks;
            for (var i = 0; i < count; i++) {
                g.split(i);
            }
            Check.equal(g.w.rocks, 3 * count, "slots");
            g.w.compact();
        }
        Check.equal(g.w.rocks, 32, "live");
        for (var i = 0; i < 32; i++) {
            Check.equal(g.w.asize[i], 2, "small");
            Test.assert(!g.w.adead[i]);
        }
        return true;
    }

    (:test)
    static function aClearedFieldBringsTheNextWave(logger as Test.Logger) as Boolean {
        var g = new Game(3);
        g.configure(new Config());
        g.newGame();
        Check.run(g, 12, 0.05);
        g.score = 260;
        g.w.rocks = 0;
        Check.run(g, 23, 0.05);
        Check.equal(g.wave, 1, "still");
        Check.run(g, 3, 0.05);
        Check.equal(g.wave, 2, "next");
        Check.equal(g.w.rocks, 4, "rocks");
        Check.equal(g.waveScore, 260, "the score it started with");
        return true;
    }

    // The same wave and score again, lives as they were, the ship in the middle and safe.
    (:test)
    static function restartingAWave(logger as Test.Logger) as Boolean {
        var g = new Game(3);
        g.configure(new Config());
        g.newGame();
        Check.run(g, 12, 0.05);
        g.lives = 2;
        g.score = 500;
        g.sx = 0.4;
        g.restartWave();
        Check.equal(g.wave, 1, "wave");
        Check.equal(g.w.rocks, 3, "rocks");
        Check.equal(g.score, 0, "score");
        Check.equal(g.lives, 2, "lives");
        Check.near(g.sx, 0.0, 0.0, "centred");
        Check.near(g.invT, 1.5, 0.0, "safe");
        return true;
    }

}
