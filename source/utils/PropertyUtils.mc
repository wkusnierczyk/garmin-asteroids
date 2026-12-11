import Toybox.Application.Properties;
import Toybox.Lang;


// Settings, read without trusting what is stored. From the sibling faces.
module PropertyUtils {

    // Typed with Properties.ValueType, which is what Properties.getValue returns: wider than
    // Application.PropertyValueType, which does not admit Array<Properties.ValueType>.
    function getPropertyElseDefault(name as String, fallback as Properties.ValueType) as Properties.ValueType {
        try {
            var value = Properties.getValue(name);
            return (value != null) ? value : fallback;
        } catch (_) {
            return fallback;
        }
    }

    // A list setting, 0 to count - 1. Anything else, a missing key included, is the default.
    function getChoice(name as String, fallback as Number, count as Number) as Number {
        var value = getPropertyElseDefault(name, fallback);
        return (value instanceof Lang.Number && value >= 0 && value < count) ? value : fallback;
    }

}
