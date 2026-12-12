import Toybox.Lang;
import Toybox.WatchUi;


// The buttons, as the game's actions (design/DESIGN.md, 6). The delegate passes the firmware's
// raw events here with the time, so a test can play them. Every function says whether the event
// was the game's; one that was not goes on to the system, which is how BACK leaves the app from
// the title and game-over screens and from nowhere else.
class Input {

    static const NONE = 0;
    static const LEFT = 1;
    static const RIGHT = 2;
    static const FIRE = 3;
    static const KICK = 4;
    // Tilt steering's neutral attitude is the one the watch is in now (11.1): tilt and tap mode's
    // level button.
    static const LEVEL = 5;

    // Milliseconds: a press on UP, when it kicks, shorter than this kicks.
    static const SHORT_TAP = 400;

    private var _g as Game;
    // When UP went down, while a release may still kick.
    private var _upAt as Number? = null;
    // When UP went down, while its release may switch continuous fire on (6.4).
    private var _upFireAt as Number? = null;
    // UP is down and has kicked, and the menu would undo it.
    private var _kicked as Boolean = false;
    // UP is down and has turned the ship by this step, which the menu turns back.
    private var _upTurned as Number = 0;
    // Which of UP, START, DOWN and BACK are down in play. A layout never has one action on two
    // buttons (6.2, #65); sync still works the held state out from all four.
    private var _down as Array<Boolean> = [false, false, false, false] as Array<Boolean>;
    // BACK went down during play, so it is the game's even if the game ended before the system
    // asks what to do with it.
    private var _backInPlay as Boolean = false;

    function initialize(game as Game) {
        _g = game;
    }

    // The action a key stands for (6.2): by the layout's buttons, or in tilt and tap mode by its level
    // and fire buttons. A kick is nothing with thrust off.
    function actionOf(key as Number) as Number {
        return actionAt(buttonOf(key));
    }

    // UP, START, DOWN and BACK as 0 to 3, the order of a layout; -1 for any other key.
    private function buttonOf(key as Number) as Number {
        return key == WatchUi.KEY_UP ? 0 : key == WatchUi.KEY_ENTER ? 1
            : key == WatchUi.KEY_DOWN ? 2 : key == WatchUi.KEY_ESC ? 3 : -1;
    }

    private function actionAt(button as Number) as Number {
        if (button < 0) {
            return NONE;
        }
        var cfg = _g.cfg;
        if (cfg.tilt) {
            // No layout: the other two buttons do nothing, and thrust is by pitch alone. Fire first,
            // as the phone's settings would have it if the two were the same.
            return button == cfg.tiltFire ? FIRE : button == cfg.tiltLevel ? LEVEL : NONE;
        }
        var action = cfg.buttons[button];
        return action == KICK && !cfg.thrust ? NONE : action;
    }

    // The game's held state, from every button that is down: a turn is held while any of its
    // buttons is, and keeps turning while one of them is DOWN or BACK (6.3); fire autofires while
    // a button off UP holds it, unless fire is continuous, where a hold adds nothing (6.4).
    private function sync() as Void {
        var left = false;
        var right = false;
        var holdsLeft = false;
        var holdsRight = false;
        var fire = false;
        for (var b = 0; b < _down.size(); b++) {
            if (!_down[b]) {
                continue;
            }
            var action = actionAt(b);
            var holds = b == 2 || b == 3;
            if (action == LEFT) {
                left = true;
                holdsLeft = holdsLeft || holds;
            } else if (action == RIGHT) {
                right = true;
                holdsRight = holdsRight || holds;
            } else if (action == FIRE && b != 0 && !_g.cfg.continuousFire) {
                fire = true;
            }
        }
        _g.heldLeft = left;
        _g.heldRight = right;
        _g.holdsLeft = holdsLeft;
        _g.holdsRight = holdsRight;
        _g.heldFire = fire;
    }

    function pressed(key as Number, now as Number) as Boolean {
        // Only BACK's own press: another button pressed while it is held says nothing about it.
        if (key == WatchUi.KEY_ESC) {
            _backInPlay = _g.playing();
        }
        if (!_g.playing()) {
            if (key == WatchUi.KEY_ENTER) {
                start();
                return true;
            }
            return false;
        }
        var action = actionOf(key);
        if (action == NONE) {
            return false;
        }
        _down[buttonOf(key)] = true;
        var alive = _g.state == Game.PLAY;
        if (action == LEVEL) {
            // Taken from the next reading, as when a game starts (11.1).
            _g.motion.capture();
            return true;
        }
        if (action == KICK) {
            if (alive && key != WatchUi.KEY_UP) {
                // Off UP, a kick is on the press: no other button has a long press to tell it from.
                _g.kick();
            } else if (alive && _g.cfg.kickOnPress) {
                _g.kickToUndo();
                _kicked = true;
            } else if (alive) {
                _upAt = now;
            }
            return true;
        }
        // No autofire on UP, whose long press opens the menu, and only DOWN and BACK keep turning,
        // a long START being the watch's controls (6.2, 6.3): sync() knows.
        sync();
        if (action == FIRE && _g.cfg.continuousFire) {
            // A press switches continuous fire on, with a shot at once, and the next press off; on
            // any button that fires (6.4). Not while the ship is down. On UP it comes on at the
            // release of a short press, as the kick does: a long UP opens the menu, and must not
            // fire on the way.
            if (alive && _g.fireOn) {
                _g.fireOn = false;
            } else if (alive && key == WatchUi.KEY_UP) {
                _upFireAt = now;
            } else if (alive) {
                startFiring();
            }
            return true;
        }
        if (action == FIRE) {
            _g.fire(Game.MIN_SHOT);
            return true;
        }
        var step = action == RIGHT ? 1 : -1;
        if (!alive) {
            return true;
        }
        _g.rotate(step);
        if (key == WatchUi.KEY_UP) {
            _upTurned = step;
        }
        return true;
    }

    function released(key as Number, now as Number) as Boolean {
        if (key == WatchUi.KEY_UP) {
            _upTurned = 0;
        }
        var action = actionOf(key);
        var button = buttonOf(key);
        if (button >= 0) {
            _down[button] = false;
        }
        // A kick off UP was made on the press; only UP's tells a tap from the menu (6.5).
        if (action == KICK && key == WatchUi.KEY_UP) {
            var at = _upAt;
            _upAt = null;
            _kicked = false;
            if (at != null && now - at < SHORT_TAP && _g.state == Game.PLAY) {
                _g.kick();
            }
        }
        // Continuous fire on UP comes on at a short press's release, with no menu since (6.4).
        if (action == FIRE && key == WatchUi.KEY_UP) {
            var fireAt = _upFireAt;
            _upFireAt = null;
            if (fireAt != null && now - fireAt < SHORT_TAP && _g.state == Game.PLAY) {
                startFiring();
            }
        }
        sync();
        return action != NONE && _g.playing();
    }

    // Continuous fire on, with a shot at once.
    private function startFiring() as Void {
        _g.fireOn = true;
        _g.fire(Game.MIN_SHOT);
    }

    // The whole key event.
    function key(key as Number) as Boolean {
        if (key == WatchUi.KEY_ESC) {
            return back();
        }
        if (!_g.playing()) {
            return false;
        }
        return actionOf(key) != NONE;
    }

    // BACK, or a swipe to the right: whether the game keeps it, rather than leave the app (6.1).
    // The system asks onBack first, and onKey only if that says no, so both end up here.
    function back() as Boolean {
        var kept = _backInPlay || _g.playing();
        _backInPlay = false;
        return kept;
    }

    // UP held for about 0.6 s: the menu opens, on every screen (6.1). In play it takes back the kick
    // or turn its press made; on the title and game-over screens the press did nothing, and the menu
    // starts no game.
    function menu() as Boolean {
        if (!_g.playing()) {
            release();
            return true;
        }
        if (_kicked) {
            _g.undoKick();
        }
        // A turn on UP: the press that opens the menu has turned the ship a step, and pausing must
        // not. A shot it fired stays fired.
        if (_upTurned != 0) {
            _g.rotate(-_upTurned);
        }
        release();
        return true;
    }

    function tap() as Boolean {
        if (!_g.playing()) {
            start();
            return true;
        }
        if (_g.cfg.tilt) {
            _g.fire(Game.MIN_SHOT);
            return true;
        }
        return false;
    }

    // Every button let go, as far as the game knows: the menu or another screen took over.
    function release() as Void {
        _upAt = null;
        _upFireAt = null;
        _kicked = false;
        _upTurned = 0;
        for (var b = 0; b < _down.size(); b++) {
            _down[b] = false;
        }
        _g.clearHeld();
    }

    private function start() as Void {
        release();
        _g.newGame();
    }

}
