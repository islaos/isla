// The click loop as a function of its phase (0..1): where the cap is, whether it has clicked, and the haptic rings.
.pragma library

function lerp(stops, phase, ease) {
    for (var i = 1; i < stops.length; i++) {
        var a = stops[i - 1],
            b = stops[i];
        if (phase <= b[0]) {
            var t = b[0] > a[0] ? (phase - a[0]) / (b[0] - a[0]) : 1;
            return a[1] + (b[1] - a[1]) * (ease ? 1 - Math.pow(1 - t, 3) : t);
        }
    }
    return stops[stops.length - 1][1];
}

// Down past actuation, up by rapid trigger, down again, out.
function travel(phase, act, rt, max) {
    var deep = Math.min(max, act + 2);
    return lerp(
        [
            [0, 0],
            [0.22, act],
            [0.3, deep],
            [0.44, deep - rt],
            [0.56, deep],
            [0.66, deep],
            [0.82, 0],
            [1, 0],
        ],
        phase,
        true
    );
}

function clicked(phase) {
    return lerp(
        [
            [0, 0],
            [0.21, 0],
            [0.22, 1],
            [0.4, 1],
            [0.44, 0],
            [0.52, 0],
            [0.55, 1],
            [0.72, 1],
            [0.76, 0],
            [1, 0],
        ],
        phase,
        false
    );
}

// Ring `i` (0 or 1): [scale, opacity].
function ring(phase, i, haptics) {
    var amp = 1 + haptics * 0.28 - i * 0.2;
    var a = haptics === 0 ? 0 : Math.max(0, 0.25 + haptics * 0.15 - i * 0.3);
    var scale = [
        [0, 0.6],
        [0.23, 0.6],
        [0.42, amp],
        [0.55, 0.6],
        [0.56, 0.6],
        [0.75, amp],
        [1, 0.6],
    ];
    var opacity = [
        [0, 0],
        [0.22, 0],
        [0.23, a],
        [0.42, 0],
        [0.55, 0],
        [0.56, a],
        [0.75, 0],
        [1, 0],
    ];
    return [lerp(scale, phase, false), lerp(opacity, phase, false)];
}
