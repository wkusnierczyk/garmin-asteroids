import Toybox.Lang;
import Toybox.Sensor;
import Toybox.System;


// Motion that writes down what the accelerometer gives, for tuning the shake and the tilt
// (design/DESIGN.md, 18.3). A watch runs one listener at a time, so the samples are taken from the
// game's own. They are logged only while the Sensor page shows: the log keeps about 10 KB.
class LoggedMotion extends Motion {

    static var logging as Boolean = false;
    // The farthest a sample came from its second's mean, in thousandths of g, on either axis.
    static var peak as Number = 0;

    function initialize() {
        Motion.initialize();
    }

    // The Sensor page needs the samples with tilt and shake both off too.
    function listens() as Boolean {
        return logging;
    }

    function onSamples(data as Sensor.SensorData) as Void {
        var accel = data.accelerometerData;
        if (logging && accel != null) {
            measure(accel.x);
            measure(accel.y);
            System.println("x " + text(accel.x) + " y " + text(accel.y) + " z " + text(accel.z));
        }
        Motion.onSamples(data);
    }

    private function measure(samples as Array<Number>) as Void {
        var sum = 0;
        for (var i = 0; i < samples.size(); i++) {
            sum += samples[i];
        }
        var mean = samples.size() == 0 ? 0 : sum / samples.size();
        for (var i = 0; i < samples.size(); i++) {
            var off = samples[i] - mean;
            if (off < 0) {
                off = -off;
            }
            if (off > peak) {
                peak = off;
            }
        }
    }

    // Hundredths of g, which keeps a second to a short line.
    private function text(samples as Array<Number>) as String {
        var line = "";
        for (var i = 0; i < samples.size(); i++) {
            line += (i == 0 ? "" : ",") + samples[i] / 10;
        }
        return line;
    }

}
