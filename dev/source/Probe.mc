import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;


// The development build's instruments, which are the hardware probes of design/DESIGN.md 18.3:
// the frames' times, the raw input events, the accelerometer, and a worst-case scene. Each has a
// screen of its own over the game, to photograph, as well as lines in the log.
class Probe extends NoProbe {

    // What shows over the game.
    private static const PAGES = ["Off", "Fps", "Frames", "Input", "Sensor"] as Array<String>;
    private static const EVENTS = 9;
    // Milliseconds between the log's summaries.
    private static const SUMMARY = 60000;

    private var _page as Number = 0;
    private var _interval as FrameStats = new FrameStats("interval");
    private var _update as FrameStats = new FrameStats("update");
    private var _draw as FrameStats = new FrameStats("draw");
    private var _recent as Float = 50.0;
    private var _summaryAt as Number = 0;
    private var _events as Array<String> = [] as Array<String>;
    private var _eventAt as Number = 0;
    // Frames with a reading, and those whose reading was a new one: how fresh getInfo() is.
    private var _readings as Number = 0;
    private var _fresh as Number = 0;
    private var _accel as Array<Number> = [0, 0, 0] as Array<Number>;
    private var _battery as Float = -1.0;
    private var _since as Number = 0;

    function initialize() {
        NoProbe.initialize();
        _since = System.getTimer();
    }

    function onStop() as Void {
        summary();
        _interval.save();
        _update.save();
        _draw.save();
    }

    function onFrame(interval as Number, update as Number) as Void {
        _interval.add(interval);
        _update.add(update);
        _recent += (interval - _recent) * 0.05;
        if (_battery < 0.0) {
            _battery = System.getSystemStats().battery;
        }
        if (_page == 4) {
            read();
        }
        var now = System.getTimer();
        if (now - _summaryAt > SUMMARY) {
            _summaryAt = now;
            summary();
        }
    }

    private function read() as Void {
        var accel = Sensor.getInfo().accel;
        if (accel == null || accel.size() < 3) {
            return;
        }
        _readings++;
        if (accel[0] != _accel[0] || accel[1] != _accel[1] || accel[2] != _accel[2]) {
            _fresh++;
        }
        _accel = accel;
    }

    private function summary() as Void {
        System.println("frames " + _interval.total() + " interval " + _interval.text()
            + " update " + _update.text() + " draw " + _draw.text()
            + " battery " + System.getSystemStats().battery.format("%.1f")
            + " memory " + System.getSystemStats().usedMemory);
    }

    function onInput(event as String, key as Number) as Void {
        var now = System.getTimer();
        // The time since the event before, which is what tells a held press from a tap.
        var line = "+" + (now - _eventAt) + " " + event + (key < 0 ? "" : " " + keyName(key));
        _eventAt = now;
        _events.add(line);
        if (_events.size() > EVENTS) {
            _events = _events.slice(1, null) as Array<String>;
        }
        System.println(now + " " + line);
    }

    private function keyName(key as Number) as String {
        switch (key) {
            case WatchUi.KEY_UP: return "UP";
            case WatchUi.KEY_DOWN: return "DOWN";
            case WatchUi.KEY_ENTER: return "START";
            case WatchUi.KEY_ESC: return "BACK";
            case WatchUi.KEY_MENU: return "MENU";
            case WatchUi.KEY_LIGHT: return "LIGHT";
            default: return key.toString();
        }
    }

    function onDrawn(dc as Graphics.Dc, g as Game, draw as Number) as Void {
        _draw.add(draw);
        hold(g);
        if (_page == 0) {
            return;
        }
        var lines = [] as Array<String>;
        if (_page == 1) {
            lines = [(1000 / _recent).format("%.1f") + " fps, " + g.w.rocks + " rocks, cap " + g.pace.cap] as Array<String>;
        } else if (_page == 2) {
            var stats = System.getSystemStats();
            lines = ["50 / 95 / worst, ms", "frame " + _interval.text(), "update " + _update.text(),
                "draw " + _draw.text(), _interval.total() + " frames",
                "wave cap " + g.pace.cap + ", last 95th " + (g.pace.last < 0 ? "-" : g.pace.last + " ms"),
                "memory " + stats.usedMemory / 1024 + " of " + stats.totalMemory / 1024 + " K",
                "battery -" + (_battery - stats.battery).format("%.1f") + "% in "
                    + (System.getTimer() - _since) / 60000 + " min"] as Array<String>;
        } else if (_page == 3) {
            lines = _events;
        } else {
            lines = ["x " + _accel[0] + "  y " + _accel[1] + "  z " + _accel[2],
                "new in " + (_readings == 0 ? 0 : 100 * _fresh / _readings) + "% of frames",
                "swing " + LoggedMotion.peak, "roll " + g.motion.roll.format("%.0f") + "  pitch "
                    + g.motion.pitch.format("%.0f")] as Array<String>;
        }
        var font = Graphics.FONT_XTINY;
        var height = dc.getFontHeight(font);
        var y = _page == 1 ? dc.getHeight() * 3 / 4 : (dc.getHeight() - lines.size() * height) / 2;
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_BLACK);
        for (var i = 0; i < lines.size(); i++) {
            dc.drawText(dc.getWidth() / 2, y + i * height, font, lines[i], Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    function addRows(menu as WatchUi.Menu2) as Void {
        menu.addItem(new WatchUi.MenuItem("Edition", Edition.label(), :devEdition, null));
        menu.addItem(new WatchUi.MenuItem("Instruments", PAGES[_page], :devPage, null));
        menu.addItem(new WatchUi.MenuItem("Worst case", "32 rocks, 4 shots", :devWorst, null));
        menu.addItem(new WatchUi.MenuItem("Clear figures", _interval.total() + " frames", :devClear, null));
    }

    function onRow(item as WatchUi.MenuItem, g as Game) as Boolean {
        var id = item.getId();
        if (id == :devEdition) {
            Edition.toggle();
            g.rebuild();
            item.setSubLabel(Edition.label());
        } else if (id == :devPage) {
            _page = (_page + 1) % PAGES.size();
            LoggedMotion.logging = _page == 4;
            item.setSubLabel(PAGES[_page]);
        } else if (id == :devWorst) {
            worstCase(g);
            item.setSubLabel("Set: resume");
        } else if (id == :devClear) {
            _interval.clear();
            _update.clear();
            _draw.clear();
            _readings = 0;
            _fresh = 0;
            LoggedMotion.peak = 0;
            _battery = -1.0;
            _since = System.getTimer();
            item.setSubLabel("0 frames");
        } else {
            return false;
        }
        return true;
    }

    // As many rocks as there can be, spread over the screen, all four shots in flight, and the ship
    // safe for ten minutes. The scene is held, not only set: after every frame, rocks shot away are
    // put back and those split off past ROCKS dropped, and spent shots fired again, so the figures
    // measure this load for as long as it lasts. It stops once less than WORST_HELD of the safety
    // is left, which is also what a restart or a respawn leaves, since each sets a shorter one.
    private static const ROCKS = 32;
    private static const WORST_SAFE = 600.0;
    private static const WORST_HELD = 60.0;
    private var _worst as Boolean = false;

    function worstCase(g as Game) as Void {
        g.w.clear();
        g.state = Game.PLAY;
        g.invT = WORST_SAFE;
        _worst = true;
        hold(g);
    }

    // After a frame's update, so its dead rocks are compacted away and w.rocks counts live ones.
    function hold(g as Game) as Void {
        if (!_worst) {
            return;
        }
        if (g.state != Game.PLAY || g.invT < WORST_HELD) {
            _worst = false;
            return;
        }
        var w = g.w;
        if (w.rocks > ROCKS) {
            w.rocks = ROCKS;
        }
        for (var i = w.rocks; i < ROCKS; i++) {
            var a = i * 8;
            var d = 0.3 + 0.2 * (i % 4);
            w.addRock(g.rng, i % 3, d * Trig.SIN[a], -d * Trig.SIN[(a + Trig.QUARTER) & Trig.MASK],
                g.fx.between(-0.2, 0.2), g.fx.between(-0.2, 0.2), 0.0);
        }
        for (var b = w.bullets; b < World.BULLETS; b++) {
            var a = 32 + b * 64;
            w.addBullet(0.0, 0.0, Trig.SIN[a], Trig.SIN[(a + Trig.QUARTER) & Trig.MASK], 1.2);
        }
    }

}
