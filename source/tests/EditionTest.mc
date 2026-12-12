import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;


// Lite's own identity. Premium's and the development build's are tested in their own trees. A
// jungle with its exclusions swapped compiles; this is what fails.
(:test :lite)
function editionIsLite(logger as Test.Logger) as Boolean {
    Test.assertEqual(Application.loadResource(Rez.Strings.AppName) as String, "Rockits");
    Test.assert(!Edition.isPremium());
    // Lite's fixed values (design/DESIGN.md, A.9).
    var cfg = Edition.config();
    Test.assert(cfg.buttons.toString().equals(Layouts.defaults(Config.LAYOUT_A).toString()));
    Test.assert(cfg.tiltLevel == 1 && cfg.tiltFire == 2);
    Test.assert(cfg.layout == Config.LAYOUT_A && !cfg.tilt && cfg.thrust && !cfg.kickOnPress && !cfg.shake);
    Test.assert(cfg.headings == 32 && cfg.range == 1.5 && cfg.tau == 1.5 && cfg.shield == 0);
    Test.assert(cfg.rocks && cfg.rockHits == Config.PASS && cfg.ramped);
    Test.assert(!cfg.selfShoot && !cfg.autoShoot && !cfg.autoRotate && !cfg.autoThrust);
    // Fire is single: no continuous fire, a hold on DOWN autofires (6.4).
    Test.assert(!cfg.continuousFire);
    return true;
}
