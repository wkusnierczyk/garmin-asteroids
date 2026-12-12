import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;


(:test)
class InputTest {

    // Layout B, which the tests of held keys and of the kick on UP are written for.
    static function layoutB() as Config {
        var cfg = new Config();
        cfg.setLayout(Config.LAYOUT_B);
        return cfg;
    }

    // A is the default and Lite's layout (6.2); then B's, C's and D's bindings.
    (:test)
    static function theLayouts(logger as Test.Logger) as Boolean {
        Check.equal(new Config().layout, Config.LAYOUT_A, "the default");
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.RIGHT, "START");
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.FIRE, "BACK");
        Check.equal(input.actionOf(WatchUi.KEY_DOWN), Input.LEFT, "DOWN");
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.KICK, "UP");
        var cfg = new Config();
        cfg.setLayout(Config.LAYOUT_C);
        cfg.thrust = false;
        g.configure(cfg);
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.FIRE, "START in C");
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.RIGHT, "BACK in C");
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.NONE, "UP without thrust");
        // D: the turns on UP and DOWN, fire on START, the kick on BACK (#55).
        cfg = new Config();
        cfg.setLayout(Config.LAYOUT_D);
        g.configure(cfg);
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.RIGHT, "UP in D");
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.FIRE, "START in D");
        Check.equal(input.actionOf(WatchUi.KEY_DOWN), Input.LEFT, "DOWN in D");
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.KICK, "BACK in D");
        return true;
    }

    // A tap turns one step; held past 0.15 s the ship goes on turning, 16 steps a second.
    (:test)
    static function rotationByTapAndByHold(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        input.pressed(WatchUi.KEY_ENTER, 0);
        g.update(0.05);
        input.released(WatchUi.KEY_ENTER, 50);
        Check.run(g, 10, 0.05);
        Check.equal(g.h, 1, "a tap");
        input.pressed(WatchUi.KEY_DOWN, 1000);
        input.released(WatchUi.KEY_DOWN, 1050);
        input.pressed(WatchUi.KEY_DOWN, 2000);
        Check.equal(g.h, 31, "two back");
        Check.run(g, 23, 0.05);
        // 20 frames past the delay at 0.8 of a step each.
        Check.equal(g.h, 15, "held");
        return true;
    }

    (:test)
    static function aShortTapKicksAndALongPressDoesNot(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        input.pressed(WatchUi.KEY_UP, 1000);
        Check.near(g.vy, 0.0, 0.0, "pressed");
        input.released(WatchUi.KEY_UP, 1399);
        Check.near(g.vy, -0.18, Check.CLOSE, "released in time");
        input.pressed(WatchUi.KEY_UP, 2000);
        input.released(WatchUi.KEY_UP, 2400);
        Check.near(g.vy, -0.18, Check.CLOSE, "too long");
        // The menu came first: the release after it kicks nothing.
        input.pressed(WatchUi.KEY_UP, 3000);
        Test.assert(input.menu());
        input.released(WatchUi.KEY_UP, 3100);
        Check.near(g.vy, -0.18, Check.CLOSE, "after the menu");
        return true;
    }

    (:test)
    static function aKickOnPressIsUndoneByTheMenu(logger as Test.Logger) as Boolean {
        var cfg = layoutB();
        cfg.kickOnPress = true;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_UP, 0);
        Check.near(g.vy, -0.18, Check.CLOSE, "pressed");
        input.menu();
        Check.near(g.vy, 0.0, 0.000001, "undone");
        // Held for the second the menu takes, while drag wears the kick down: what is left of it
        // goes, and the speed from before it is as if it had never been.
        g.vx = 0.3;
        input.pressed(WatchUi.KEY_UP, 1000);
        Check.run(g, 20, 0.05);
        input.menu();
        Check.near(g.vy, 0.0, 0.000001, "undone after a second");
        Check.near(g.vx, 0.3 * Physics.dragFactor(1.0, 1.5), Check.CLOSE, "the rest of the speed");
        g.vx = 0.0;
        // Released before the menu, it stays.
        input.pressed(WatchUi.KEY_UP, 2000);
        input.released(WatchUi.KEY_UP, 2100);
        input.menu();
        Check.near(g.vy, -0.18, Check.CLOSE, "kept");
        return true;
    }

    // Tilt and tap mode uses no layout (6.2): the level button levels and turns nothing, the fire
    // button fires and autofires, the other two do nothing. A long UP still opens the menu, with
    // nothing to undo, and BACK stays in the game. Thrust is by pitch alone.
    (:test)
    static function tiltModesButtons(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.tilt = true;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.NONE, "UP");
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.LEVEL, "START levels");
        Check.equal(input.actionOf(WatchUi.KEY_DOWN), Input.FIRE, "DOWN fires");
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.NONE, "BACK, which kicks in layout A");
        Test.assertMessage(input.pressed(WatchUi.KEY_ENTER, 0), "START's");
        input.released(WatchUi.KEY_ENTER, 100);
        Check.equal(g.h, 0, "START turns nothing");
        Check.equal(g.w.bullets, 0, "and fires nothing");
        input.pressed(WatchUi.KEY_DOWN, 1000);
        Check.equal(g.w.bullets, 1, "DOWN fired");
        Test.assertMessage(g.heldFire, "and autofires");
        input.released(WatchUi.KEY_DOWN, 1100);
        Test.assertMessage(!g.heldFire, "let go");
        Test.assertMessage(!input.pressed(WatchUi.KEY_UP, 2000), "UP does nothing");
        Test.assertMessage(input.menu(), "a long UP opens the menu");
        Check.equal(g.h, 0, "nothing to turn back");
        Check.near(g.vy, 0.0, 0.0, "nor a kick to undo");
        input.released(WatchUi.KEY_UP, 2700);
        Test.assertMessage(!input.pressed(WatchUi.KEY_ESC, 3000), "BACK does nothing");
        Check.near(g.vy, 0.0, 0.0, "no kick on BACK");
        Test.assertMessage(input.back(), "BACK stays in the game");
        Check.run(g, 10, 0.05);
        // The player's buttons: fire on UP fires once, without autofire, and levelling is on BACK.
        cfg.tiltLevel = 3;
        cfg.tiltFire = 0;
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.LEVEL, "BACK levels");
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.FIRE, "UP fires");
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.NONE, "START");
        Check.equal(input.actionOf(WatchUi.KEY_DOWN), Input.NONE, "DOWN");
        input.pressed(WatchUi.KEY_UP, 4000);
        Check.equal(g.w.bullets, 2, "UP fired");
        Test.assertMessage(!g.heldFire, "no autofire on UP");
        Test.assertMessage(input.menu(), "a long UP still opens the menu");
        Check.equal(g.w.bullets, 2, "and the shot stays fired");
        Test.assertMessage(input.pressed(WatchUi.KEY_ESC, 5000), "BACK's, to level");
        Test.assertMessage(input.back(), "and still the game's");
        // Back to buttons: the layout again.
        cfg.tilt = false;
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.KICK, "BACK kicks in layout A");
        return true;
    }

    // A button's four choices, as actions, and the presets' defaults, each a whole layout (6.2).
    (:test)
    static function theChoicesAndThePresets(logger as Test.Logger) as Boolean {
        var actions = [Input.LEFT, Input.RIGHT, Input.KICK, Input.FIRE];
        Check.equal(Layouts.CHOICES.size(), 4, "four choices");
        for (var c = 0; c < actions.size(); c++) {
            Check.equal(Layouts.actionOf(c), actions[c], "choice " + c);
        }
        var presets = [
            [Input.LEFT, Input.RIGHT, Input.FIRE, Input.KICK],
            [Input.KICK, Input.RIGHT, Input.LEFT, Input.FIRE],
            [Input.KICK, Input.FIRE, Input.LEFT, Input.RIGHT],
            [Input.RIGHT, Input.FIRE, Input.LEFT, Input.KICK]
        ];
        Check.equal(Layouts.PREFIXES.size(), presets.size(), "four presets");
        Check.equal(Layouts.DEFAULTS.size(), presets.size(), "a default for each");
        for (var l = 0; l < presets.size(); l++) {
            Test.assertEqual(Layouts.defaults(l).toString(), presets[l].toString());
            // Each action on exactly one button (#65).
            for (var c = 0; c < actions.size(); c++) {
                Test.assertMessage(Layouts.DEFAULTS[l].indexOf(c) >= 0, "preset " + l + ", choice " + c);
            }
            for (var b = 0; b < Layouts.BUTTONS.size(); b++) {
                Check.equal(SettingRows.defaultOf(Layouts.PREFIXES[l] + Layouts.BUTTONS[b]), Layouts.DEFAULTS[l][b],
                    "the setting's default");
            }
        }
        // Tilt and tap mode's buttons: START levels and DOWN fires by default.
        var cfg = new Config();
        Check.equal(cfg.tiltLevel, SettingRows.defaultOf("tiltLevel"), "level");
        Check.equal(cfg.tiltFire, SettingRows.defaultOf("tiltFire"), "fire");
        Check.equal(cfg.tiltLevel, 1, "START");
        Check.equal(cfg.tiltFire, 2, "DOWN");
        return true;
    }

    // BACK leaves the app from the title and game-over screens and from nowhere else.
    (:test)
    static function backIsTheGamesDuringPlay(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        input.pressed(WatchUi.KEY_ESC, 0);
        Test.assert(input.back());
        // A swipe, with no press before it.
        Test.assert(input.back());
        // Pressed to fire as the game ends, it is still not a wish to leave, whichever way and in
        // whichever order the firmware tells of it.
        input.pressed(WatchUi.KEY_ESC, 1000);
        g.state = Game.OVER;
        Test.assert(input.back());
        input.released(WatchUi.KEY_ESC, 1050);
        g.state = Game.PLAY;
        input.pressed(WatchUi.KEY_ESC, 1500);
        g.state = Game.OVER;
        input.released(WatchUi.KEY_ESC, 1550);
        Test.assert(input.key(WatchUi.KEY_ESC));
        // Nor is one held to fire while another button steers.
        g.state = Game.PLAY;
        input.pressed(WatchUi.KEY_ESC, 1700);
        input.pressed(WatchUi.KEY_DOWN, 1800);
        input.released(WatchUi.KEY_DOWN, 1850);
        g.state = Game.OVER;
        input.released(WatchUi.KEY_ESC, 1900);
        Test.assert(input.back());
        // The next press is.
        input.pressed(WatchUi.KEY_ESC, 2000);
        Test.assert(!input.back());
        g.state = Game.TITLE;
        Test.assert(!input.key(WatchUi.KEY_ESC));
        return true;
    }

    (:test)
    static function startAndTapStartAGame(logger as Test.Logger) as Boolean {
        var g = new Game(1);
        g.configure(new Config());
        var input = new Input(g);
        Test.assert(input.pressed(WatchUi.KEY_ENTER, 0));
        Check.equal(g.state, Game.PLAY, "by START");
        Test.assert(!input.tap());
        g.state = Game.OVER;
        Test.assert(input.tap());
        Check.equal(g.state, Game.PLAY, "by a tap");
        return true;
    }

    // A long UP on the title and game-over screens opens the menu too, for Settings and About, and
    // starts no game; a short UP there does nothing (6.1, #46).
    (:test)
    static function aLongUpOpensTheMenuOnEveryScreen(logger as Test.Logger) as Boolean {
        var g = new Game(1);
        g.configure(layoutB());
        var input = new Input(g);
        var screens = [Game.TITLE, Game.OVER] as Array<Number>;
        for (var i = 0; i < screens.size(); i++) {
            g.state = screens[i];
            g.score = 70;
            Test.assert(!input.pressed(WatchUi.KEY_UP, 0));
            Test.assert(!input.key(WatchUi.KEY_UP));
            Test.assert(!input.released(WatchUi.KEY_UP, 100));
            Check.equal(g.state, screens[i], "a short UP does nothing");
            Test.assert(!input.pressed(WatchUi.KEY_UP, 1000));
            Test.assertMessage(input.menu(), "a long UP opens the menu");
            Test.assert(!input.released(WatchUi.KEY_UP, 1700));
            Check.equal(g.state, screens[i], "and starts no game");
            Check.equal(g.score, 70, "nor touches the last one");
        }
        // In play, as before: the menu opens, and takes back the kick the press made.
        var cfg = layoutB();
        cfg.kickOnPress = true;
        g.configure(cfg);
        g.newGame();
        input.pressed(WatchUi.KEY_UP, 2000);
        Test.assertMessage(g.vy < -0.1, "the press kicks");
        Test.assert(input.menu());
        input.released(WatchUi.KEY_UP, 2700);
        Check.equal(g.state, Game.PLAY, "the game goes on under it");
        Check.near(g.vy, 0.0, Check.CLOSE, "no kick");
        return true;
    }

    (:test)
    static function holdingFireRepeats(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        input.pressed(WatchUi.KEY_ESC, 0);
        Check.equal(g.w.bullets, 1, "at once");
        Check.run(g, 5, 0.05);
        Check.equal(g.w.bullets, 2, "after 0.25 s");
        input.released(WatchUi.KEY_ESC, 250);
        Check.run(g, 5, 0.05);
        Check.equal(g.w.bullets, 2, "let go");
        return true;
    }

    // Continuous fire (6.4, #60): a press switches it on with a shot at once, the shots follow every
    // AUTOFIRE within the bullet limit, a hold adds nothing, and the next press switches it off.
    (:test)
    static function continuousFireTogglesOnAPress(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.continuousFire = true;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_DOWN, 0);
        Check.equal(g.w.bullets, 1, "a shot at once");
        Test.assertMessage(g.fireOn, "switched on");
        Test.assertMessage(!g.heldFire, "the hold adds nothing");
        Check.run(g, 21, 0.01);
        Check.equal(g.w.bullets, 1, "none before 0.22 s");
        Check.run(g, 2, 0.01);
        Check.equal(g.w.bullets, 2, "the next at 0.22 s, the button still down");
        input.released(WatchUi.KEY_DOWN, 230);
        Test.assertMessage(g.fireOn, "let go: still on");
        Check.run(g, 25, 0.01);
        Check.equal(g.w.bullets, 3, "and every 0.22 s");
        Check.run(g, 50, 0.01);
        Check.equal(g.w.bullets, 4, "four in flight at most");
        input.pressed(WatchUi.KEY_DOWN, 2000);
        Test.assertMessage(!g.fireOn, "the next press switches it off");
        input.released(WatchUi.KEY_DOWN, 2100);
        Check.run(g, 200, 0.01);
        Check.equal(g.w.bullets, 0, "no more shots, the last ones gone");
        // Single, the default: a press fires a shot and switches nothing on.
        g.configure(new Config());
        input.pressed(WatchUi.KEY_DOWN, 5000);
        Check.equal(g.w.bullets, 1, "single: a shot");
        Test.assertMessage(!g.fireOn && g.heldFire, "single: the hold autofires");
        input.released(WatchUi.KEY_DOWN, 5100);
        return true;
    }

    // Continuous fire is a fire button the game holds: it goes when the held buttons go (6.4, #60).
    // Off on a pause, a lost ship, a new game and a change of settings; a wave keeps it; a press while
    // the ship is down switches nothing on.
    (:test)
    static function continuousFireStopsWhereItShould(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.continuousFire = true;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_DOWN, 0);
        input.released(WatchUi.KEY_DOWN, 100);
        Test.assert(g.fireOn);
        // A wave starts: it stays on.
        g.waveT = 0.01;
        g.update(0.05);
        Test.assertMessage(g.wave == 1 && g.fireOn, "a wave keeps it");
        // The pause menu, a long UP.
        input.pressed(WatchUi.KEY_UP, 1000);
        Test.assert(input.menu());
        Test.assertMessage(!g.fireOn, "the pause menu");
        input.released(WatchUi.KEY_UP, 1700);
        input.pressed(WatchUi.KEY_DOWN, 2000);
        input.released(WatchUi.KEY_DOWN, 2100);
        Test.assert(g.fireOn);
        // The view hidden, by the menu or another screen.
        input.release();
        Test.assertMessage(!g.fireOn, "the view hidden");
        input.pressed(WatchUi.KEY_DOWN, 3000);
        input.released(WatchUi.KEY_DOWN, 3100);
        g.killShip();
        Test.assertMessage(!g.fireOn, "a lost ship");
        input.pressed(WatchUi.KEY_DOWN, 4000);
        input.released(WatchUi.KEY_DOWN, 4100);
        Test.assertMessage(!g.fireOn, "a press while the ship is down");
        // The last life lost: game over, with it off; a new game starts with it off.
        g.lives = 1;
        Check.run(g, 40, 0.05);
        Test.assert(g.state == Game.PLAY);
        input.pressed(WatchUi.KEY_DOWN, 6000);
        input.released(WatchUi.KEY_DOWN, 6100);
        Test.assert(g.fireOn);
        g.killShip();
        Check.run(g, 40, 0.05);
        Test.assertMessage(g.state == Game.OVER && !g.fireOn, "game over");
        g.newGame();
        Test.assertMessage(!g.fireOn, "a new game");
        input.pressed(WatchUi.KEY_DOWN, 8000);
        input.released(WatchUi.KEY_DOWN, 8100);
        g.configure(cfg);
        Test.assertMessage(!g.fireOn, "a change of settings");
        return true;
    }

    // Continuous fire governs whichever button fires (6.4, #60): on UP, where a long press opens the
    // menu, a short press switches it on at its release and a press switches it off; tilt and tap
    // mode's fire button too, and the tap stays a single shot.
    (:test)
    static function continuousFireOnAnyFireButton(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.continuousFire = true;
        cfg.buttons = [Input.FIRE, Input.RIGHT, Input.LEFT, Input.KICK] as Array<Number>;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        // A long UP opens the menu and fires nothing on the way, though held 0.6 s.
        input.pressed(WatchUi.KEY_UP, 0);
        Test.assertMessage(!g.fireOn, "not on UP's press");
        Check.run(g, 12, 0.05);
        Check.equal(g.w.bullets, 0, "nothing while UP is held");
        Test.assert(input.menu());
        input.released(WatchUi.KEY_UP, 700);
        Test.assertMessage(!g.fireOn, "the menu came: not on");
        Check.equal(g.w.bullets, 0, "no shot from the long UP");
        // A short UP: on at its release, with a shot.
        input.pressed(WatchUi.KEY_UP, 1000);
        Check.equal(g.w.bullets, 0, "nothing on the press");
        input.released(WatchUi.KEY_UP, 1100);
        Test.assertMessage(g.fireOn, "a short UP switched it on at its release");
        Check.equal(g.w.bullets, 1, "with a shot");
        Check.run(g, 5, 0.05);
        Check.equal(g.w.bullets, 2, "UP's continuous fire");
        input.pressed(WatchUi.KEY_UP, 2000);
        Test.assertMessage(!g.fireOn, "a press while on switches it off, on the press");
        input.released(WatchUi.KEY_UP, 2100);
        Test.assertMessage(!g.fireOn, "and its release leaves it off");
        // A press of 0.4 s or longer is no short UP, even if the menu never came.
        input.pressed(WatchUi.KEY_UP, 3000);
        input.released(WatchUi.KEY_UP, 3500);
        Test.assertMessage(!g.fireOn, "too long for a short UP");
        // Tilt and tap mode: the fire button, DOWN.
        var tilt = new Config();
        tilt.tilt = true;
        tilt.continuousFire = true;
        g = Check.emptyGame(tilt);
        input = new Input(g);
        input.tap();
        Check.equal(g.w.bullets, 1, "the tap fires a shot");
        Test.assertMessage(!g.fireOn, "and switches nothing on");
        Check.run(g, 5, 0.05);
        input.pressed(WatchUi.KEY_DOWN, 1000);
        input.released(WatchUi.KEY_DOWN, 1100);
        Check.equal(g.w.bullets, 2, "the fire button fired");
        Test.assertMessage(g.fireOn, "and switched it on");
        Check.run(g, 5, 0.05);
        Check.equal(g.w.bullets, 3, "continuous fire in tilt and tap mode");
        input.pressed(WatchUi.KEY_ENTER, 2000);
        Test.assertMessage(g.fireOn, "the level button leaves it on");
        return true;
    }

    // Both rotate buttons together are no chord: in layout B, DOWN and START are the watch's lock
    // (design/DESIGN.md, 6.1). Each press turns its step, and the shield stays down.
    (:test)
    static function bothRotateButtonsOnlyTurn(logger as Test.Logger) as Boolean {
        var cfg = layoutB();
        cfg.shield = 2;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_DOWN, 1000);
        Check.equal(g.h, 31, "the first press");
        input.pressed(WatchUi.KEY_ENTER, 1100);
        Check.equal(g.h, 0, "the second press");
        Test.assert(!g.shield.isActive());
        return true;
    }

    // Layout A (6.2): UP and START turn, DOWN fires, BACK kicks on the press. A held rotate button
    // turns its one step only, since a long UP opens the menu and a long START the watch's controls.
    (:test)
    static function layoutA(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.LEFT, "UP");
        Check.equal(input.actionOf(WatchUi.KEY_ENTER), Input.RIGHT, "START");
        Check.equal(input.actionOf(WatchUi.KEY_DOWN), Input.FIRE, "DOWN");
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.KICK, "BACK");
        input.pressed(WatchUi.KEY_ENTER, 0);
        Check.run(g, 20, 0.05);
        Check.equal(g.h, 1, "held a second: one step");
        input.released(WatchUi.KEY_ENTER, 1000);
        input.pressed(WatchUi.KEY_UP, 2000);
        Check.run(g, 20, 0.05);
        Check.equal(g.h, 0, "and back");
        input.released(WatchUi.KEY_UP, 3000);
        input.pressed(WatchUi.KEY_ESC, 4000);
        Check.near(g.vy, -0.18, Check.CLOSE, "kicked on the press");
        input.released(WatchUi.KEY_ESC, 4100);
        Check.near(g.vy, -0.18, Check.CLOSE, "and only once");
        input.pressed(WatchUi.KEY_DOWN, 5000);
        Check.equal(g.w.bullets, 1, "fired");
        input.released(WatchUi.KEY_DOWN, 5100);
        // A long UP: its press turns a step, and the menu it opens turns it back.
        input.pressed(WatchUi.KEY_UP, 6000);
        Check.equal(g.h, 31, "the press turned");
        Test.assert(input.menu());
        Check.equal(g.h, 0, "the menu turned it back");
        // A tap and its release, then another press: the menu takes back only the last.
        input.pressed(WatchUi.KEY_UP, 7000);
        input.released(WatchUi.KEY_UP, 7100);
        input.pressed(WatchUi.KEY_UP, 8000);
        Check.equal(g.h, 30, "two taps");
        input.menu();
        Check.equal(g.h, 31, "one back");
        cfg.thrust = false;
        Check.equal(input.actionOf(WatchUi.KEY_ESC), Input.NONE, "BACK without thrust");
        Check.equal(input.actionOf(WatchUi.KEY_UP), Input.LEFT, "UP without thrust");
        return true;
    }

    // Layout D (6.2, #55): UP turns right, a step a press, which the menu a long UP opens turns back;
    // START fires and autofires while held; DOWN turns left and keeps turning; BACK kicks on the press.
    (:test)
    static function layoutD(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.setLayout(Config.LAYOUT_D);
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_UP, 0);
        Check.equal(g.h, 1, "the press turned");
        Check.run(g, 20, 0.05);
        Check.equal(g.h, 1, "held a second: one step");
        Test.assert(input.menu());
        Check.equal(g.h, 0, "the menu turned it back");
        input.released(WatchUi.KEY_UP, 1000);
        input.pressed(WatchUi.KEY_ENTER, 2000);
        Check.equal(g.w.bullets, 1, "START fired at once");
        Test.assertMessage(g.heldFire, "and autofires");
        Check.run(g, 5, 0.05);
        Check.equal(g.w.bullets, 2, "again after 0.25 s");
        input.released(WatchUi.KEY_ENTER, 2250);
        Test.assertMessage(!g.heldFire, "let go");
        input.pressed(WatchUi.KEY_DOWN, 3000);
        Check.run(g, 20, 0.05);
        Test.assertMessage(g.h < 31, "DOWN held keeps turning left");
        input.released(WatchUi.KEY_DOWN, 4000);
        // The ship points where DOWN left it: the kick's size, whatever its direction.
        input.pressed(WatchUi.KEY_ESC, 5000);
        Check.near(g.vx * g.vx + g.vy * g.vy, 0.18 * 0.18, Check.CLOSE, "BACK kicked on the press");
        return true;
    }

    // A turn on START is by the press alone in every layout, B's included (6.3); on DOWN it keeps
    // turning.
    (:test)
    static function onlyDownAndBackKeepTurning(logger as Test.Logger) as Boolean {
        var g = Check.emptyGame(layoutB());
        var input = new Input(g);
        input.pressed(WatchUi.KEY_ENTER, 0);
        Check.run(g, 20, 0.05);
        Check.equal(g.h, 1, "START held a second");
        input.released(WatchUi.KEY_ENTER, 1000);
        input.pressed(WatchUi.KEY_DOWN, 2000);
        Check.run(g, 20, 0.05);
        // Left from 1: about 14 steps in the second, a step a press and 16 a second after 0.15 s.
        Test.assertMessage((1 - g.h + 32) % 32 > 10, "DOWN held a second keeps turning");
        return true;
    }

    // A preset the player made (6.2): fire on UP fires once, without autofire; a kick on START is on
    // the press; a turn on BACK keeps turning; a button with nothing does nothing.
    (:test)
    static function aPresetOfThePlayers(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.buttons = [Input.FIRE, Input.KICK, Input.NONE, Input.LEFT] as Array<Number>;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_UP, 0);
        Check.run(g, 10, 0.05);
        Check.equal(g.w.bullets, 1, "one shot from UP");
        input.released(WatchUi.KEY_UP, 500);
        input.pressed(WatchUi.KEY_ENTER, 1000);
        Check.near(g.vy, -0.18, Check.CLOSE, "kicked on START's press");
        input.released(WatchUi.KEY_ENTER, 1100);
        Test.assertMessage(!input.pressed(WatchUi.KEY_DOWN, 2000), "DOWN does nothing");
        input.pressed(WatchUi.KEY_ESC, 3000);
        Check.run(g, 20, 0.05);
        Test.assertMessage(g.h < 31 && g.h > 0, "BACK held keeps turning");
        return true;
    }

    // An action on two buttons works on both (6.2): one let go leaves the other's turn, autofire
    // and kick as they were.
    (:test)
    static function anActionOnTwoButtons(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.buttons = [Input.LEFT, Input.FIRE, Input.LEFT, Input.FIRE] as Array<Number>;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_DOWN, 0);
        input.pressed(WatchUi.KEY_UP, 100);
        input.released(WatchUi.KEY_UP, 200);
        Test.assertMessage(g.heldLeft && g.holdsLeft, "DOWN still turns after a tap on UP");
        input.pressed(WatchUi.KEY_ESC, 300);
        input.pressed(WatchUi.KEY_ENTER, 400);
        input.released(WatchUi.KEY_ENTER, 500);
        Test.assertMessage(g.heldFire, "BACK still autofires after a tap on START");
        input.released(WatchUi.KEY_ESC, 600);
        input.released(WatchUi.KEY_DOWN, 700);
        Test.assertMessage(!g.heldLeft && !g.heldFire, "all let go");
        // Kicks on UP, on release, and on BACK: BACK's release does not touch UP's tap.
        cfg.buttons = [Input.KICK, Input.NONE, Input.NONE, Input.KICK] as Array<Number>;
        g.configure(cfg);
        // Straight up again after the turns above.
        g.h = 0;
        input.pressed(WatchUi.KEY_UP, 1000);
        input.pressed(WatchUi.KEY_ESC, 1050);
        Check.near(g.vy, -0.18, Check.CLOSE, "BACK kicked on its press");
        input.released(WatchUi.KEY_ESC, 1100);
        Check.near(g.vy, -0.18, Check.CLOSE, "and nothing on its release");
        input.released(WatchUi.KEY_UP, 1200);
        Test.assertMessage(g.vy < -0.18 - Check.CLOSE, "UP's tap kicked on its release");
        return true;
    }

    // Kicks on UP, on the press, and on BACK: a BACK kick while UP is held stays when UP's long press
    // opens the menu, which takes back UP's own kick alone (Codex on #29).
    (:test)
    static function theMenuTakesBackOnlyUpsKick(logger as Test.Logger) as Boolean {
        var cfg = new Config();
        cfg.buttons = [Input.KICK, Input.NONE, Input.NONE, Input.KICK] as Array<Number>;
        cfg.kickOnPress = true;
        var g = Check.emptyGame(cfg);
        var input = new Input(g);
        input.pressed(WatchUi.KEY_UP, 0);
        g.h = 8;
        input.pressed(WatchUi.KEY_ESC, 100);
        input.menu();
        Check.near(g.vx, 0.18, Check.CLOSE, "BACK's kick, to the right, stays");
        Check.near(g.vy, 0.0, Check.CLOSE, "UP's, upward, is taken back");
        return true;
    }

}
