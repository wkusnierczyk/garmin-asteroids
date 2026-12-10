import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;


// Lite's own identity. Premium's and the development build's are tested in their own trees. A
// jungle with its exclusions swapped compiles; this is what fails.
(:test :lite)
function editionIsLite(logger as Test.Logger) as Boolean {
    Test.assertEqual(Application.loadResource(Rez.Strings.AppName) as String, "Working Title");
    Test.assert(!Edition.isPremium());
    return true;
}
