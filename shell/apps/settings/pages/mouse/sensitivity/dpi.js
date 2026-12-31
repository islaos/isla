// The DPI scale: a log position over the control's range, the steps it snaps to and its marks.
.pragma library

var presets = [400, 800, 1600, 3200];
var marks = [100, 400, 1600, 6400, 32000];

function share(dpi, min, max) {
    return max > min && dpi > 0 ? Math.max(0, Math.min(1, Math.log(dpi / min) / Math.log(max / min))) : 0;
}

function stepAt(dpi) {
    return dpi < 1000 ? 50 : dpi < 5000 ? 100 : 500;
}

function clamp(dpi, min, max) {
    return Math.max(min, Math.min(max, dpi));
}

// The value under a slider position.
function at(pos, min, max) {
    var dpi = min * Math.pow(max / min, pos);
    return clamp(Math.round(dpi / stepAt(dpi)) * stepAt(dpi), min, max);
}

// The next value one key press away.
function next(dpi, dir, min, max) {
    var step = stepAt(dir < 0 ? dpi - 1 : dpi);
    var to = dir > 0 ? Math.floor(dpi / step) + 1 : Math.ceil(dpi / step) - 1;
    return clamp(to * step, min, max);
}

// A typed value, on the device's own step.
function typed(text, control) {
    var dpi = parseInt(text, 10);
    if (isNaN(dpi)) return control.value;
    var step = control.step || 1;
    return clamp(Math.round(dpi / step) * step, control.min, control.max);
}
