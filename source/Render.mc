import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;


// Draws the game, and changes nothing of it (design/DESIGN.md, 15). Vector lines on black; every
// place and size is a share of the screen, so any round screen gets the same picture.
class Render {

    private static const CENTRE = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    // A shot or a respawn blinks the ship this often, in seconds.
    private static const BLINK = 0.15;
    // The shield flickers for its last FLICKER_FROM seconds, every FLICKER.
    private static const FLICKER_FROM = 0.4;
    private static const FLICKER = 0.08;

    private var _palette as Palette;
    private var _w as Number = 0;
    private var _c as Float = 0.0;
    private var _s as Float = 0.0;
    private var _pen as Number = 1;
    private var _thin as Number = 1;
    private var _spark as Number = 1;
    private var _bullet as Float = 1.5;
    // The texts' fonts, by their share of the screen: the system's nearest.
    private var _scoreFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _waveFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _titleFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _labelFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _promptFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _hintFont as Graphics.FontType = Graphics.FONT_SMALL;
    private var _name as String;
    private var _gameOver as String;
    private var _start as String;
    private var _again as String;
    private var _exit as String;
    private var _wave as String;
    private var _best as String;
    private var _hint as String;
    // The score and the wave as texts, made again only when they change.
    private var _scoreOf as Number = 0;
    private var _scoreText as String = "0";
    private var _waveOf as Number = 0;
    private var _waveText as String = "";
    private var _bestOf as Number = -1;
    private var _bestText as String = "";

    function initialize() {
        _palette = new Palette();
        _name = string(Rez.Strings.Title);
        _gameOver = string(Rez.Strings.GameOver);
        _start = string(Rez.Strings.StartPrompt);
        _again = string(Rez.Strings.AgainPrompt);
        _exit = string(Rez.Strings.ExitHint);
        _wave = string(Rez.Strings.WaveMessage);
        _best = string(Rez.Strings.BestScore);
        _hint = string(Rez.Strings.TitleHint);
    }

    private function string(id as ResourceId) as String {
        return Application.loadResource(id) as String;
    }

    function layout(dc as Graphics.Dc) as Void {
        _w = dc.getWidth();
        _c = _w / 2.0;
        _s = _c - 1.0;
        _pen = _palette.pen > 0 ? _palette.pen : atLeastOne(_w / 190.0);
        _thin = atLeastOne(_pen * 0.65);
        _spark = atLeastOne(_pen * 1.2);
        var r = Physics.BULLET_R * _s;
        _bullet = r > 1.5 ? r : 1.5;
        _scoreFont = fontFor(dc, 0.085, null);
        _waveFont = fontFor(dc, 0.06, null);
        _titleFont = fontFor(dc, 0.11, _name);
        _labelFont = fontFor(dc, 0.04, null);
        _promptFont = fontFor(dc, 0.06, null);
        _hintFont = fontFor(dc, 0.045, _hint);
    }

    private function atLeastOne(width as Float) as Number {
        var n = Math.round(width).toNumber();
        return n < 1 ? 1 : n;
    }

    // The largest of the system's text fonts whose letters are no taller than a share of the
    // screen, and in which text, if given, stays within the middle of the screen. A font's height
    // takes in its line spacing, about a quarter more than its size.
    private function fontFor(dc as Graphics.Dc, share as Float, text as String?) as Graphics.FontType {
        var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY];
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= share * 1.35 * _w
                    && (text == null || dc.getTextWidthInPixels(text, fonts[i]) < _w * 0.84)) {
                return fonts[i];
            }
        }
        return Graphics.FONT_XTINY;
    }

    function draw(dc as Graphics.Dc, g as Game) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        // Behind the title and the final score the rocks are only scenery.
        drawRocks(dc, g.w, g.playing() ? _palette.rock : _palette.scenery);
        drawBullets(dc, g.w);
        drawParticles(dc, g.w);
        if (g.state == Game.PLAY) {
            drawShip(dc, g);
            drawShield(dc, g);
        }
        if (g.state == Game.TITLE) {
            drawTitle(dc, g);
            return;
        }
        drawHud(dc, g);
        if (g.state == Game.OVER) {
            drawOver(dc, g);
        }
    }

    private function drawRocks(dc as Graphics.Dc, w as World, colour as Number) as Void {
        dc.setPenWidth(_pen);
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        var sines = Trig.SIN;
        var ux = Outline.DX;
        var uy = Outline.DY;
        for (var i = 0; i < w.rocks; i++) {
            var cx = _c + w.ax[i] * _s;
            var cy = _c + w.ay[i] * _s;
            var turn = (w.arot[i] * Trig.PER_RADIAN).toNumber();
            // The rotation and the radius in one: a vertex is (ux, uy) turned and scaled.
            var radius = Rocks.RADIUS[w.asize[i]] * _s;
            var sin = sines[turn & Trig.MASK] * radius;
            var cos = sines[(turn + Trig.QUARTER) & Trig.MASK] * radius;
            var seed = w.aseed[i];
            var x0 = 0.0;
            var y0 = 0.0;
            var x1 = 0.0;
            var y1 = 0.0;
            for (var k = 0; k < Outline.VERTICES; k++) {
                // Outline.next and Outline.share, written out: this runs for every vertex of
                // every rock in every frame.
                seed = seed * 1664525 + 1013904223;
                var f = 0.72 + ((seed >> 16) & 0xFF) * 0.0012941177;
                var x = cx + (ux[k] * cos - uy[k] * sin) * f;
                var y = cy + (ux[k] * sin + uy[k] * cos) * f;
                if (k == 0) {
                    x0 = x;
                    y0 = y;
                } else {
                    dc.drawLine(x1, y1, x, y);
                }
                x1 = x;
                y1 = y;
            }
            dc.drawLine(x1, y1, x0, y0);
        }
    }

    private function drawBullets(dc as Graphics.Dc, w as World) as Void {
        dc.setColor(_palette.bullet, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < w.bullets; i++) {
            dc.fillCircle(_c + w.bx[i] * _s, _c + w.by[i] * _s, _bullet);
        }
    }

    private function drawParticles(dc as Graphics.Dc, w as World) as Void {
        dc.setColor(_palette.spark, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < w.particles; i++) {
            if (_palette.fades) {
                dc.setColor(_palette.faded(_palette.spark, w.plife[i] / w.pmax[i]), Graphics.COLOR_TRANSPARENT);
            }
            dc.fillRectangle(_c + w.px[i] * _s - _spark / 2, _c + w.py[i] * _s - _spark / 2, _spark, _spark);
        }
    }

    private function drawShip(dc as Graphics.Dc, g as Game) as Void {
        // Invulnerable, the ship blinks.
        if (g.invT > 0.0 && (g.invT / BLINK).toNumber() % 2 == 0) {
            return;
        }
        var x = _c + g.sx * _s;
        var y = _c + g.sy * _s;
        var size = Physics.SHIP_R * _s;
        var sin = g.headings.dx[g.h] * size;
        var cos = -g.headings.dy[g.h] * size;
        if (g.flameT > 0.0 || g.thrust > 0.0) {
            dc.setPenWidth(_pen);
            dc.setColor(g.flameT > 0.0 && g.autoKick ? _palette.autoFlame : _palette.flame,
                Graphics.COLOR_TRANSPARENT);
            // At its widest, 0.6, still narrower than the wings.
            var flicker = 0.1 * ((g.t * 1000).toNumber() % 7) / 6;
            var half = (0.4 + flicker) * (g.flameT > 0.0 ? 1.0 : 0.75 + 0.45 * g.thrust);
            polyline(dc, ShipShape.flame(half), x, y, sin, cos, false);
        }
        dc.setPenWidth(_pen);
        dc.setColor(_palette.ship, Graphics.COLOR_TRANSPARENT);
        polyline(dc, ShipShape.HULL, x, y, sin, cos, true);
    }

    private function drawShield(dc as Graphics.Dc, g as Game) as Void {
        var sh = g.shield;
        var x = _c + g.sx * _s;
        var y = _c + g.sy * _s;
        var r = Physics.SHIELD_R * _s;
        if (sh.phase == NoShield.ACTIVE) {
            if (g.cfg.timedShield() && sh.left < FLICKER_FROM && (sh.left / FLICKER).toNumber() % 2 == 0) {
                return;
            }
            // A pulse of about three a second.
            var pulse = 0.6 + 0.25 * Trig.SIN[(g.t * 18 * Trig.PER_RADIAN).toNumber() & Trig.MASK];
            dc.setPenWidth(_pen);
            dc.setColor(_palette.faded(_palette.accent, pulse), Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(x, y, r);
        } else if (sh.phase == NoShield.RECHARGING && sh.span > 0.0) {
            // Clockwise from the top, as far as the recharge has come. An arc from an angle to
            // itself is a whole circle, so the first degrees are left out.
            var degrees = (360 * (1.0 - sh.left / sh.span)).toNumber();
            if (degrees < 2) {
                return;
            }
            dc.setPenWidth(_thin);
            dc.setColor(_palette.dim, Graphics.COLOR_TRANSPARENT);
            if (degrees >= 360) {
                dc.drawCircle(x, y, r);
            } else {
                dc.drawArc(x, y, r, Graphics.ARC_CLOCKWISE, 90, (450 - degrees) % 360);
            }
        }
    }

    // A shape of (x, y) pairs, y down, scaled and turned by (sin, cos), its origin at (x, y).
    private function polyline(dc as Graphics.Dc, points as Array<Float>, x as Float, y as Float,
            sin as Float, cos as Float, closed as Boolean) as Void {
        var n = points.size();
        var x1 = x + points[0] * cos - points[1] * sin;
        var y1 = y + points[0] * sin + points[1] * cos;
        var x0 = x1;
        var y0 = y1;
        for (var i = 2; i < n; i += 2) {
            var x2 = x + points[i] * cos - points[i + 1] * sin;
            var y2 = y + points[i] * sin + points[i + 1] * cos;
            dc.drawLine(x1, y1, x2, y2);
            x1 = x2;
            y1 = y2;
        }
        if (closed) {
            dc.drawLine(x1, y1, x0, y0);
        }
    }

    private function drawHud(dc as Graphics.Dc, g as Game) as Void {
        if (g.score != _scoreOf) {
            _scoreOf = g.score;
            _scoreText = g.score.toString();
        }
        write(dc, _c, _w * 0.13, _scoreFont, _palette.text, _scoreText);
        // The ship on the screen is one of the lives.
        var spare = g.state == Game.PLAY ? g.lives - 1 : g.lives;
        dc.setPenWidth(_thin);
        dc.setColor(_palette.dim, Graphics.COLOR_TRANSPARENT);
        var gap = _w * 0.06;
        var x = _c - (spare - 1) * gap / 2;
        for (var i = 0; i < spare; i++) {
            polyline(dc, ShipShape.HULL, x + i * gap, _w * 0.88, 0.0, _w * 0.022, true);
        }
        if (g.state == Game.PLAY && g.waveMsgT > 0.0) {
            if (g.wave != _waveOf) {
                _waveOf = g.wave;
                _waveText = Lang.format(_wave, [g.wave]);
            }
            write(dc, _c, _c + _w * 0.2, _waveFont, _palette.accent, _waveText);
        }
    }

    private function drawTitle(dc as Graphics.Dc, g as Game) as Void {
        write(dc, _c, _c - _w * 0.18, _labelFont, _palette.dim, Edition.label());
        write(dc, _c, _c - _w * 0.08, _titleFont, _palette.accent, _name);
        write(dc, _c, _c + _w * 0.05, _promptFont, _palette.text, _start);
        write(dc, _c, _c + _w * 0.15, _hintFont, _palette.dim, _hint);
    }

    private function drawOver(dc as Graphics.Dc, g as Game) as Void {
        if (g.best != _bestOf) {
            _bestOf = g.best;
            _bestText = Lang.format(_best, [g.best]);
        }
        write(dc, _c, _c - _w * 0.18, _hintFont, _palette.dim, _bestText);
        write(dc, _c, _c - _w * 0.05, _titleFont, _palette.accent, _gameOver);
        write(dc, _c, _c + _w * 0.07, _promptFont, _palette.text, _again);
        write(dc, _c, _c + _w * 0.15, _hintFont, _palette.dim, _exit);
    }

    private function write(dc as Graphics.Dc, x as Float, y as Float, font as Graphics.FontType,
            colour as Number, text as String) as Void {
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, CENTRE);
    }

}
