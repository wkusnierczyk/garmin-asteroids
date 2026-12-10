import Toybox.Application.Storage;
import Toybox.Lang;


// The best score, kept on the watch. Each edition is an app of its own, so each keeps its own.
module HighScore {

    const KEY = "best";

    function load() as Number {
        var value = Storage.getValue(KEY);
        return value instanceof Lang.Number ? value : 0;
    }

    function save(score as Number) as Void {
        Storage.setValue(KEY, score);
    }

}
