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

    // Milliseconds: a press on UP shorter than this kicks, and two rotate presses closer than
    // this are one chord.
    static const SHORT_TAP = 400;
    static const CHORD = 150;

    private var _g as Game;
    // When UP went down, while a release may still kick.
    private var _upAt as Number? = null;
    // UP is down and has kicked, and the menu would undo it.
    private var _kicked as Boolean = false;
    // The last rotate press and its direction, which a chord takes back.
    private var _turnedAt as Number = 0;
    private var _turned as Number = 0;
    // BACK went down during play, so it is the game's even if the game ended before the system
    // asks what to do with it.
    private var _backInPlay as Boolean = false;

    function initialize(game as Game) {
        _g = game;
    }

    // The action a key stands for, by the layout.
    function actionOf(key as Number) as Number {
        var cfg = _g.cfg;
        if (key == WatchUi.KEY_DOWN) {
            return LEFT;
        }
        if (key == WatchUi.KEY_ENTER) {
            return cfg.layoutA ? FIRE : RIGHT;
        }
        if (key == WatchUi.KEY_ESC) {
            return cfg.layoutA ? RIGHT : FIRE;
        }
        if (key == WatchUi.KEY_UP && cfg.thrust) {
            return KICK;
        }
        return NONE;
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
        var alive = _g.state == Game.PLAY;
        if (action == KICK) {
            if (alive && _g.cfg.kickOnPress) {
                _g.kick();
                _kicked = true;
            } else if (alive) {
                _upAt = now;
            }
            return true;
        }
        if (action == FIRE) {
            _g.heldFire = true;
            _g.fire(Game.MIN_SHOT);
            return true;
        }
        var step = action == RIGHT ? 1 : -1;
        if (step > 0) {
            _g.heldRight = true;
        } else {
            _g.heldLeft = true;
        }
        if (!alive) {
            return true;
        }
        if (_g.heldLeft && _g.heldRight && _g.shield.onChord(_g)) {
            // The first of the two presses has turned the ship already.
            if (now - _turnedAt < CHORD) {
                _g.rotate(-_turned);
            }
            return true;
        }
        _turnedAt = now;
        _turned = step;
        _g.rotate(step);
        return true;
    }

    function released(key as Number, now as Number) as Boolean {
        var action = actionOf(key);
        if (action == KICK) {
            var at = _upAt;
            _upAt = null;
            _kicked = false;
            if (at != null && now - at < SHORT_TAP && _g.state == Game.PLAY) {
                _g.kick();
            }
        } else if (action == FIRE) {
            _g.heldFire = false;
        } else if (action == LEFT) {
            _g.heldLeft = false;
        } else if (action == RIGHT) {
            _g.heldRight = false;
        }
        return action != NONE && _g.playing();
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

    // UP held for a second. Whether the menu opens: it takes back the kick its press made.
    function menu() as Boolean {
        if (!_g.playing()) {
            return false;
        }
        if (_kicked) {
            _g.undoKick();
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
        _kicked = false;
        _g.clearHeld();
    }

    private function start() as Void {
        release();
        _g.newGame();
    }

}
