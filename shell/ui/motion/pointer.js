// The last pointer position any MotionArea saw, shared so hover from content moving under a resting pointer selects nothing.
.pragma library

let last = null;

// Whether the pointer stands somewhere else than at the last sighting. The
// first sighting after forget() is only the baseline: a list built under a
// resting pointer gets a hover at the spot the pointer already was. Content
// moving under a still pointer maps it back with float noise, so a move is
// half a pixel or more; smaller steps add up against the kept sighting.
function moved(x, y) {
    if (last !== null && Math.abs(last.x - x) < 0.5 && Math.abs(last.y - y) < 0.5)
        return false;
    const was = last;
    last = {
        x: x,
        y: y
    };
    return was !== null;
}

function forget() {
    last = null;
}
