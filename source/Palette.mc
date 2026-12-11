import Toybox.Application;
import Toybox.Lang;


// The colours, and the line's width (design/DESIGN.md, 15.1). resources/palette has the AMOLED
// ones; resources-mip/palette, which monkey.jungle puts over them for the 64-colour screens, has
// those screens' own, since nothing tells the two apart at run time.
class Palette {

    var rock as Number;
    // The rocks behind the title and the final score.
    var scenery as Number;
    var ship as Number;
    var flame as Number;
    // The flame of a kick the autopilot gave.
    var autoFlame as Number;
    var bullet as Number;
    var text as Number;
    var dim as Number;
    var accent as Number;
    var spark as Number;
    // Whether a colour can be dimmed by degrees.
    var fades as Boolean;
    // The line's width in pixels; 0 is a 190th of the screen's.
    var pen as Number;

    function initialize() {
        var p = Application.loadResource(Rez.JsonData.Palette) as Dictionary<String, Number>;
        rock = p["rock"] as Number;
        scenery = p["scenery"] as Number;
        ship = p["ship"] as Number;
        flame = p["flame"] as Number;
        autoFlame = p["autoFlame"] as Number;
        bullet = p["bullet"] as Number;
        text = p["text"] as Number;
        dim = p["dim"] as Number;
        accent = p["accent"] as Number;
        spark = p["spark"] as Number;
        fades = (p["fades"] as Number) == 1;
        pen = p["pen"] as Number;
    }

    // A colour at a share of its brightness, 0 to 1; whole where the screen has no degrees.
    function faded(colour as Number, share as Float) as Number {
        if (!fades) {
            return colour;
        }
        var r = (((colour >> 16) & 0xFF) * share).toNumber();
        var g = (((colour >> 8) & 0xFF) * share).toNumber();
        var b = ((colour & 0xFF) * share).toNumber();
        return (r << 16) | (g << 8) | b;
    }

}
