// A picked colour's forms: the hex hyprpicker prints, and the rgb() and hsl() strings the result's actions copy.
.pragma library

// { hex: "#FB9769", rgb: "rgb(251, 151, 105)", hsl: "hsl(19, 95%, 70%)" }
// from hyprpicker's output, or null when it holds no #RRGGBB.
function parse(out) {
    const m = /#([0-9a-fA-F]{6})\b/.exec(out || "");
    if (!m) return null;
    const n = parseInt(m[1], 16);
    const r = (n >> 16) & 255,
        g = (n >> 8) & 255,
        b = n & 255;
    return {
        hex: "#" + m[1].toUpperCase(),
        rgb: "rgb(" + r + ", " + g + ", " + b + ")",
        hsl: hsl(r, g, b),
    };
}

// CSS hsl() of 8-bit channels, hue in degrees, rounded to whole units.
function hsl(r, g, b) {
    const R = r / 255,
        G = g / 255,
        B = b / 255;
    const max = Math.max(R, G, B),
        min = Math.min(R, G, B);
    const l = (max + min) / 2;
    const d = max - min;
    let h = 0,
        s = 0;
    if (d > 0) {
        s = d / (1 - Math.abs(2 * l - 1));
        if (max === R) h = ((G - B) / d) % 6;
        else if (max === G) h = (B - R) / d + 2;
        else h = (R - G) / d + 4;
        h = (Math.round(h * 60) + 360) % 360;
    }
    return "hsl(" + h + ", " + Math.round(s * 100) + "%, " + Math.round(l * 100) + "%)";
}
