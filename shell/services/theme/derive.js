// Derives a theme's full token set from the few it gives, holding the contrast targets (docs/themes.md).
.pragma library
.import "color.js" as C

// Every token a theme has, in the order docs/themes.md lists them. A theme
// gives `sheet` and `ink` at least; every other token is derived here from
// the ones it gives, so overriding `sheet` alone moves the whole ladder.
var names = ["rest", "sheet", "raised", "raisedHigh", "overlay", "hover", "selected", "input", "ink", "inkDim", "inkFaint", "inkDisabled", "line", "border", "fill", "fillHover", "fillPress", "accent", "inkOnAccent", "accentTint", "accentTint2", "danger", "dangerTint", "inkOnDanger", "success", "successFill", "inkOnSuccess", "successTint", "warning", "warningTint", "attention", "attentionTint", "tip", "tipInk", "scrim", "shadow", "restShadow", "knob", "bubbleOut", "chip", "chipEdge", "well", "mention"];

// Contrast targets per text role (WCAG ratios over every surface text
// sits on): AA is 4.5 for body text, 3 for UI boundaries. Disabled text is
// exempt from AA (WCAG 1.4.3) and kept at 3.
var targets = {
    dark: {
        ink: 12,
        inkDim: 7,
        inkFaint: 4.6,
        inkDisabled: 3
    },
    light: {
        ink: 9,
        inkDim: 7,
        inkFaint: 5.5,
        inkDisabled: 3
    }
};

// The least ratio between two adjacent surface steps (sheet to raised,
// raised to overlay, sheet to hover) unless the theme sets `ladder`.
var ladders = {
    dark: 1.28,
    light: 1.09
};

var white = C.rgba(1, 1, 1, 1);
var black = C.rgba(0, 0, 0, 1);

function surfaces(t, dark, ladder) {
    const s = {};
    s.sheet = t.sheet;
    s.rest = t.rest || s.sheet;
    s.raised = t.raised || C.step(s.sheet, t.ink, ladder);
    s.raisedHigh = t.raisedHigh || (dark && t.overlay ? t.overlay : C.step(s.raised, t.ink, ladder));
    s.overlay = t.overlay || (dark ? s.raisedHigh : C.mix(s.sheet, white, 0.65));
    s.hover = t.hover || C.step(s.sheet, t.ink, ladder);
    s.input = t.input || (dark ? s.raised : s.overlay);
    return s;
}

// The text roles: ink lifted (dark) or sunk (light) to its target over
// every surface, the quieter levels the same hue moved toward the sheet
// as far as their targets allow, or the theme's own lifted to them. On a
// mid-tone ladder (a palette's surfaces) the targets shrink to what white
// or black can reach there, keeping the levels apart and above AA.
function text(t, s, dark, fix) {
    const goal = targets[dark ? "dark" : "light"];
    const bgs = [s.rest, s.sheet, s.raised, s.raisedHigh, s.overlay, s.hover, s.input];
    const reach = C.worst(dark ? white : black, bgs);
    const out = {};
    out.ink = fix ? C.legibleOn(t.ink, bgs, Math.min(goal.ink, Math.max(7, 0.9 * reach)), dark) : t.ink;
    const inkC = C.worst(out.ink, bgs);
    const want = {
        inkDim: Math.max(5.5, Math.min(goal.inkDim, goal.inkDim / goal.ink * inkC)),
        inkFaint: goal.inkFaint,
        inkDisabled: goal.inkDisabled
    };
    for (const name of ["inkDim", "inkFaint", "inkDisabled"]) {
        if (t[name])
            out[name] = fix ? C.legibleOn(t[name], bgs, want[name], dark) : t[name];
        else
            out[name] = C.quieter(out.ink, s.sheet, bgs, want[name]);
    }
    out.bgs = bgs;
    return out;
}

// The selected row: the accent tinted into the sheet, as strong as it can
// be while faint text still holds AA on it and disabled text 3:1.
function selected(t, s, ink, accent, dark) {
    if (t.selected)
        return t.selected;
    let pick = s.sheet;
    for (let k = 1; k <= 16; k++) {
        const c = C.mix(s.sheet, accent, (dark ? 0.34 : 0.22) * k / 16);
        if (C.contrast(ink.inkFaint, c) < 4.5 || C.contrast(ink.inkDisabled, c) < 3)
            break;
        pick = c;
    }
    return pick;
}

function status(t, bgs, dark, fix) {
    const seed = (name, d, l) => t[name] || C.parse(dark ? d : l);
    const legible = c => fix ? C.legibleOn(c, bgs, 4.5, dark) : c;
    const o = {};
    o.danger = legible(seed("danger", "#e78284", "#d20f39"));
    o.dangerTint = t.dangerTint || C.alpha(o.danger, dark ? 0.16 : 0.12);
    o.inkOnDanger = C.inkOn(o.danger, t.inkOnDanger);
    o.success = legible(seed("success", "#5ccf8f", "#1a7048"));
    o.successFill = t.successFill || C.parse("#2ec27e");
    o.inkOnSuccess = C.inkOn(o.successFill, t.inkOnSuccess);
    o.successTint = t.successTint || C.alpha(o.success, dark ? 0.16 : 0.14);
    o.warning = legible(seed("warning", "#e5c890", "#8a5a00"));
    o.warningTint = t.warningTint || C.alpha(o.warning, dark ? 0.16 : 0.14);
    o.attention = legible(seed("attention", "#fb9769", "#b8541f"));
    o.attentionTint = t.attentionTint || C.alpha(o.attention, dark ? 0.18 : 0.2);
    return o;
}

// Tooltips, inverse in both modes.
function tips(t, s, ink, dark) {
    const tip = t.tip || (dark ? C.mix(ink.ink, white, 0.4) : C.parse("#1d1f26"));
    return {
        tip: tip,
        tipInk: C.inkOn(tip, t.tipInk || (dark ? s.sheet : s.overlay))
    };
}

// Lines, fills, tints and the rest, each the theme's own when it gives one.
function extras(t, s, ink, accent, dark) {
    const fills = dark ? [0.12, 0.17, 0.22] : [0.07, 0.11, 0.15];
    const o = Object.assign(tips(t, s, ink, dark), {
        line: C.alpha(ink.ink, dark ? 0.14 : 0.13),
        border: C.quieter(ink.ink, s.sheet, [s.sheet, s.raised, s.input, s.overlay], 3),
        fill: C.alpha(ink.ink, fills[0]),
        fillHover: C.alpha(ink.ink, fills[1]),
        fillPress: C.alpha(ink.ink, fills[2]),
        accentTint: C.alpha(accent, dark ? 0.2 : 0.14),
        accentTint2: C.alpha(accent, dark ? 0.32 : 0.22),
        scrim: dark ? C.rgba(0, 0, 0, 0.55) : C.parse("rgba(16, 24, 40, 0.28)"),
        shadow: dark ? C.rgba(0, 0, 0, 0.55) : C.parse("rgba(16, 24, 40, 0.18)"),
        restShadow: dark ? C.rgba(0, 0, 0, 0) : C.parse("rgba(16, 24, 40, 0.16)"),
        knob: dark ? ink.ink : white,
        bubbleOut: C.mix(s.sheet, accent, dark ? 0.3 : 0.2)
    });
    for (const name of ["line", "border", "fill", "fillHover", "fillPress", "accentTint", "accentTint2", "scrim", "shadow", "restShadow", "knob", "bubbleOut"])
        if (t[name])
            o[name] = t[name];
    return o;
}

// The faces a chip, field or segmented well sit on, and the semantic tint
// washes. Dark keeps the translucent fills and tints. Light turns them
// opaque: `fill` (ink at 7 to 12%) reads as a grey smear there, and a 12 to
// 20% alpha of a status hue turns to mud on `raised` and drops its own ink
// under 4.5:1, so the chip is `overlay` with a `line` hairline, the well is
// `raised`, and each tint is a wash of the hue over `overlay`.
function faces(t, s, out, dark) {
    const wash = (hue, pct) => C.mix(s.overlay, out[hue], pct);
    const o = {
        chip: dark ? out.fill : s.overlay,
        chipEdge: dark ? C.rgba(0, 0, 0, 0) : out.line,
        well: dark ? out.fill : s.raised,
        mention: dark ? out.warningTint : wash("warning", 0.08)
    };
    if (!dark)
        for (const [tint, hue, pct] of [["accentTint", "accent", 0.1], ["dangerTint", "danger", 0.09], ["successTint", "success", 0.1], ["warningTint", "warning", 0.1], ["attentionTint", "attention", 0.13]])
            if (!t[tint])
                o[tint] = wash(hue, pct);
    for (const name of ["chip", "chipEdge", "well", "mention"])
        if (t[name])
            o[name] = t[name];
    return o;
}

// The full token set (color objects) for `variant` ("dark" or "light")
// from `given` (color objects by token name, `sheet` and `ink` required).
// `fix` false keeps every given text and status color exactly as given
// (a theme's "contrast": "exact").
function derive(variant, given, ladder, fix) {
    const dark = variant !== "light";
    const s = surfaces(given, dark, ladder || ladders[dark ? "dark" : "light"]);
    const ink = text(given, s, dark, fix);
    let accent = given.accent || C.parse(dark ? "#8caaee" : "#1e66f5");
    s.selected = selected(given, s, ink, accent, dark);
    // Accent and status text hold AA on the selected row too.
    const bgs = ink.bgs.concat([s.selected]);
    if (fix)
        accent = C.legibleOn(accent, bgs, 4.5, dark);
    const out = Object.assign({}, s, status(given, bgs, dark, fix), extras(given, s, ink, accent, dark));
    for (const name of ["ink", "inkDim", "inkFaint", "inkDisabled"])
        out[name] = ink[name];
    out.accent = accent;
    out.inkOnAccent = C.inkOn(accent, given.inkOnAccent);
    return Object.assign(out, faces(given, s, out, dark));
}
