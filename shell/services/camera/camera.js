// The floating camera's settings: their defaults and limits, each shape's ratio, and the camera format closest to the quality asked for.
.pragma library

// Saved as one object (IslaSettings.camera); a missing key takes this.
// `size` is the frame's shorter side; `corners` 0 (square) to 1 (fully
// round); `x` and `y` place the picture inside the frame, -1 to 1;
// `place` is the window's top left in layout coordinates and the frame it
// had there, null before the first open. `device` is a camera's id, "" the system's default.
const DEFAULTS = {
    device: "",
    quality: "auto",
    shape: "circle",
    size: 240,
    corners: 0.3,
    mirror: true,
    zoom: 1,
    x: 0,
    y: 0,
    brightness: 0,
    contrast: 0,
    saturation: 0,
    border: "none",
    place: null,
};

const LIMITS = {
    size: [120, 1080],
    corners: [0, 1],
    zoom: [1, 4],
    x: [-1, 1],
    y: [-1, 1],
    brightness: [-1, 1],
    contrast: [-1, 1],
    saturation: [-1, 1],
};
const RATIOS = { circle: 1, square: 1, standard: 4 / 3, wide: 16 / 9, tall: 3 / 4 };
const CHOICES = { shape: Object.keys(RATIOS), quality: ["auto", "720", "1080"], border: ["none", "light", "accent"] };
// For QML, which cannot see a library's top-level const.
function defaults() {
    return DEFAULTS;
}

// [lowest, highest] of a numeric setting.
function limit(key) {
    return LIMITS[key];
}

function shapes() {
    return CHOICES.shape;
}

function clamp(v, low, high) {
    return Math.max(low, Math.min(high, v));
}

// A window's place and frame, or null.
function rect(value) {
    const keys = ["x", "y", "width", "height"];
    return keys.every((k) => Number.isFinite(value?.[k]))
        ? { x: value.x, y: value.y, width: value.width, height: value.height }
        : null;
}

const OTHERS = { mirror: Boolean, device: (value) => String(value ?? ""), place: rect };

// One setting made valid; undefined when `key` is not a setting or the
// value makes no sense for it.
function valid(key, value) {
    if (key in LIMITS) return Number.isFinite(value) ? clamp(value, ...LIMITS[key]) : undefined;
    if (key in CHOICES) return CHOICES[key].includes(value) ? value : undefined;
    // Never `OTHERS[key]?.(value)`: Qt 6.11's QML engine crashes on it.
    const make = OTHERS[key];
    return make ? make(value) : undefined;
}

// The saved object over the defaults, every value valid.
function settings(saved) {
    const out = {};
    for (const key of Object.keys(DEFAULTS)) out[key] = valid(key, saved?.[key] ?? DEFAULTS[key]) ?? DEFAULTS[key];
    return out;
}

function ratio(shape) {
    return RATIOS[shape] ?? 1;
}

// The camera format closest to `quality` ("auto" is 720): at least its
// height when there is one, then the frame rate nearest 30, then the shape
// nearest 16:9 (many cameras list a 4:3 of the same height).
function format(formats, quality) {
    const want = quality === "1080" ? 1080 : 720;
    const cost = (f) => {
        const h = f.resolution.height;
        const size = h >= want ? h - want : 10000 + want - h;
        const rate = f.maxFrameRate >= 30 ? f.maxFrameRate - 30 : 1000 - f.maxFrameRate;
        return [f.maxFrameRate < 24 ? 1 : 0, size, rate, Math.abs(f.resolution.width - (h * 16) / 9)];
    };
    const less = (a, b) => {
        const i = a.findIndex((v, n) => v !== b[n]);
        return i >= 0 && a[i] < b[i];
    };
    return formats.reduce((best, f) => (best === null || less(cost(f), cost(best)) ? f : best), null);
}
