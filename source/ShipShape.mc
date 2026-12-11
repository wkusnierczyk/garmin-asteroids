import Toybox.Lang;


// The ship's outline and its flame, as (x, y) pairs in units of the hull's radius, the nose up
// (design/DESIGN.md, 15.2). A space shuttle seen from above, in outline: a slim body, swept wings and
// the engines' block at the tail, and not the notched triangle of 1979 (15.5). Every point but the
// nose is within the hull's circle, and the nose is where bullets start. The body is no slimmer than
// this because the hull is some 25 pixels wide, 17 on the smaller screens, and its two sides would
// run together.
module ShipShape {

    var HULL as Array<Float> = [
        0.0, -1.2,
        0.27, -0.75,
        0.3, -0.1,
        0.52, 0.22,
        0.82, 0.56,
        0.34, 0.7,
        0.38, 0.92,
        -0.38, 0.92,
        -0.34, 0.7,
        -0.82, 0.56,
        -0.52, 0.22,
        -0.3, -0.1,
        -0.27, -0.75
    ] as Array<Float>;

    // Two tongues from the tail, the length as given; the array is made once.
    var _flame as Array<Float> = [-0.2, 1.0, -0.12, 1.4, 0.0, 1.1, 0.12, 1.4, 0.2, 1.0] as Array<Float>;

    function flame(long as Float) as Array<Float> {
        _flame[3] = long;
        _flame[7] = long;
        return _flame;
    }

}
