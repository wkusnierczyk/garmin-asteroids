import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;


(:test :premium)
function editionIsPremium(logger as Test.Logger) as Boolean {
    Test.assertEqual(Application.loadResource(Rez.Strings.AppName) as String, "Working Title Premium");
    Test.assert(Edition.isPremium());
    return true;
}
