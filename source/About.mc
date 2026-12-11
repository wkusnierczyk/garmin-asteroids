import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;


// The About page: the version on the watch, the commit it was built from, and the contact
// (design/DESIGN.md, 16.4). An app can read neither of the first two for itself, so make writes
// them into a string resource before every build; see STAMP in the Makefile. From Matrix Time.
module About {

    const ID = "about";
    const LABEL_FONT = Graphics.FONT_XTINY;
    const VALUE_FONT = Graphics.FONT_SMALL;

    // The page, as label and value in turn.
    function page() as Array<String> {
        var ids = [Rez.Strings.AboutVersion, Rez.Strings.AppVersion, Rez.Strings.AboutBuild,
            Rez.Strings.AppCommit, Rez.Strings.AboutContact, Rez.Strings.AboutContactAddress] as Array<ResourceId>;
        var lines = [] as Array<String>;
        for (var i = 0; i < ids.size(); i++) {
            lines.add(Application.loadResource(ids[i]) as String);
        }
        return lines;
    }

    // page() as one block in the middle: each label over its value, half a label between pairs.
    function drawPage(dc as Graphics.Dc) as Void {
        var lines = page();
        var label = dc.getFontHeight(LABEL_FONT);
        var value = dc.getFontHeight(VALUE_FONT);
        var pairs = lines.size() / 2;
        var y = (dc.getHeight() - pairs * (label + value) - (pairs - 1) * (label / 2)) / 2;
        for (var i = 0; i < lines.size(); i++) {
            var isLabel = i % 2 == 0;
            dc.setColor(isLabel ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(dc.getWidth() / 2, y, isLabel ? LABEL_FONT : VALUE_FONT, lines[i], Graphics.TEXT_JUSTIFY_CENTER);
            y += isLabel ? label : value + label / 2;
        }
    }

}


class AboutView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        About.drawPage(dc);
    }

}


// Select does nothing, and back goes back.
class AboutDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        return true;
    }

}
