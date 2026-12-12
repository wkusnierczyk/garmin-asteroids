import Toybox.Application.Properties;
import Toybox.Lang;


// The button layouts (design/DESIGN.md, 6.2): four presets, A, B, C and D, each giving UP, START,
// DOWN and BACK one of four choices. Lite plays A's default, fixed; in Premium the player can
// change any button of any preset, stored as <a|b|c|d><Up|Start|Down|Back>, and reset a preset.
// A layout always gives each choice to exactly one button (#65): on the watch a button's new choice
// swaps with the button that had it (SettingsMenu.swap), and a layout the phone set otherwise is
// made whole as the settings are read (PremiumConfig.whole).
// Tilt and tap mode uses no layout: it has a level button and a fire button of its own (6.2, 11.1).
module Layouts {

    // The keys' prefixes, by layout, and the buttons' names, in a layout's order.
    const PREFIXES = ["a", "b", "c", "d"] as Array<String>;
    const BUTTONS = ["Up", "Start", "Down", "Back"] as Array<String>;

    // A button's choices, the values of its setting in their order (turn left, turn right, thrust,
    // fire), as Input's actions: LEFT 1, RIGHT 2, KICK 4, FIRE 3.
    const CHOICES = [1, 2, 4, 3] as Array<Number>;

    // Each preset's default, the choices of UP, START, DOWN and BACK.
    const DEFAULTS = [
        [0, 1, 3, 2],
        [2, 1, 0, 3],
        [2, 3, 0, 1],
        [1, 3, 0, 2]
    ] as Array<Array<Number>>;

    // The action of a button's choice.
    function actionOf(choice as Number) as Number {
        return CHOICES[choice];
    }

    // A preset's default, as the actions of UP, START, DOWN and BACK.
    function defaults(layout as Number) as Array<Number> {
        var choices = DEFAULTS[layout];
        var actions = new [choices.size()] as Array<Number>;
        for (var i = 0; i < choices.size(); i++) {
            actions[i] = actionOf(choices[i]);
        }
        return actions;
    }

    // Puts a preset's buttons back to its default, and its reset back to keep. Premium's
    // properties only: in Lite they are not declared, and this is never called.
    function reset(layout as Number) as Void {
        var prefix = PREFIXES[layout];
        var choices = DEFAULTS[layout];
        try {
            for (var i = 0; i < BUTTONS.size(); i++) {
                Properties.setValue(prefix + BUTTONS[i], choices[i]);
            }
            Properties.setValue(prefix + "Reset", 0);
        } catch (e) {
        }
    }

}
