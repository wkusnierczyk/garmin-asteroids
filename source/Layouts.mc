import Toybox.Application.Properties;
import Toybox.Lang;


// The button layouts (design/DESIGN.md, 6.2): three presets, A, B and C, each giving UP, START,
// DOWN and BACK one of Input's actions. Lite plays A's default, fixed; in Premium the player can
// change any button of any preset, stored as <a|b|c><Up|Start|Down|Back>, and reset a preset.
module Layouts {

    // The keys' prefixes, by layout, and the buttons' names, in a layout's order.
    const PREFIXES = ["a", "b", "c"] as Array<String>;
    const BUTTONS = ["Up", "Start", "Down", "Back"] as Array<String>;

    // Each preset's default, the actions of UP, START, DOWN and BACK: Input's NONE 0, LEFT 1,
    // RIGHT 2, FIRE 3, KICK 4, LEVEL 5, which are also the indices of the settings' values.
    const DEFAULTS = [
        [1, 2, 3, 4],
        [4, 2, 1, 3],
        [4, 3, 1, 2]
    ] as Array<Array<Number>>;

    // A copy of a preset's default.
    function defaults(layout as Number) as Array<Number> {
        return DEFAULTS[layout].slice(0, null);
    }

    // Puts a preset's buttons back to its default, and its reset back to keep. Premium's
    // properties only: in Lite they are not declared, and this is never called.
    function reset(layout as Number) as Void {
        var prefix = PREFIXES[layout];
        var actions = DEFAULTS[layout];
        try {
            for (var i = 0; i < BUTTONS.size(); i++) {
                Properties.setValue(prefix + BUTTONS[i], actions[i]);
            }
            Properties.setValue(prefix + "Reset", 0);
        } catch (e) {
        }
    }

}
