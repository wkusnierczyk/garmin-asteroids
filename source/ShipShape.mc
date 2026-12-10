import Toybox.Lang;


// The ship's outline and its flame, as (x, y) pairs in units of the hull's radius, the nose up
// (design/DESIGN.md, 15.2). Our own: a long nose over two short wings and a flat tail, and not the
// notched triangle of 1979 (15.5). Every point but the nose is within the hull's circle, and the
// nose is where bullets start. Seven edges, since the hull is some 25 pixels wide.
module ShipShape {

    var HULL as Array<Float> = [
        0.0, -1.2,
        0.36, 0.1,
        0.9, 0.42,
        0.3, 0.9,
        -0.3, 0.9,
        -0.9, 0.42,
        -0.36, 0.1
    ] as Array<Float>;

    // Two tongues from the tail, the length as given; the array is made once.
    var _flame as Array<Float> = [-0.2, 1.0, -0.12, 1.4, 0.0, 1.1, 0.12, 1.4, 0.2, 1.0] as Array<Float>;

    function flame(long as Float) as Array<Float> {
        _flame[3] = long;
        _flame[7] = long;
        return _flame;
    }

}
