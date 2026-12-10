import Toybox.Attention;
import Toybox.Lang;


// Vibration, the game's one feedback channel (design/DESIGN.md, 15.4), and the backlight, which
// is held on while playing (4.2).
module Feedback {

    // Made once: a kick must not allocate.
    var _kick as Array<Attention.VibeProfile>? = null;
    var _hit as Array<Attention.VibeProfile>? = null;

    function kick() as Void {
        if (_kick == null) {
            _kick = [new Attention.VibeProfile(50, 20)] as Array<Attention.VibeProfile>;
        }
        Attention.vibrate(_kick as Array<Attention.VibeProfile>);
    }

    function hit() as Void {
        if (_hit == null) {
            _hit = [new Attention.VibeProfile(100, 160)] as Array<Attention.VibeProfile>;
        }
        Attention.vibrate(_hit as Array<Attention.VibeProfile>);
    }

    // Keeps the screen lit. Whether the watch allowed it: one with burn-in protection throws
    // once the screen has been held on for about a minute (the SDK's Attention.backlight), and
    // then the watch's own timeout, which every button press restarts, is what is left.
    function light() as Boolean {
        try {
            Attention.backlight(true);
            return true;
        } catch (e) {
            return false;
        }
    }

}
