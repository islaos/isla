// The tokens the surfaces and text leave: tooltips, lines, fills, tints, and the faces of chips, fields and wells (docs/themes.md).
.pragma library
.import "../color.js" as C

var white = C.rgba(1, 1, 1, 1);

// Tooltips, inverse in both modes.
function tips(t, s, ink, dark) {
    const tip = t.tip || (dark ? C.mix(ink.ink, white, 0.4) : C.parse("#1d1f26"));
    return {
        tip: tip,
        tipInk: C.inkOn(tip, t.tipInk || (dark ? s.sheet : s.overlay)),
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
        scrim: dark ? C.rgba(0, 0, 0, 0.55) : C.parse("rgba(16, 24, 40, 0.28)"), // i18n: not text
        shadow: dark ? C.rgba(0, 0, 0, 0.55) : C.parse("rgba(16, 24, 40, 0.18)"), // i18n: not text
        restShadow: dark ? C.rgba(0, 0, 0, 0) : C.parse("rgba(16, 24, 40, 0.16)"), // i18n: not text
        knob: dark ? ink.ink : white,
        bubbleOut: C.mix(s.sheet, accent, dark ? 0.3 : 0.2),
    });
    for (const name of [
        "line",
        "border",
        "fill",
        "fillHover",
        "fillPress",
        "accentTint",
        "accentTint2",
        "scrim",
        "shadow",
        "restShadow",
        "knob",
        "bubbleOut",
    ])
        if (t[name]) o[name] = t[name];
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
        mention: dark ? out.warningTint : wash("warning", 0.08),
    };
    if (!dark)
        for (const [tint, hue, pct] of [
            ["accentTint", "accent", 0.1],
            ["dangerTint", "danger", 0.09],
            ["successTint", "success", 0.1],
            ["warningTint", "warning", 0.1],
            ["attentionTint", "attention", 0.13],
        ])
            if (!t[tint]) o[tint] = wash(hue, pct);
    for (const name of ["chip", "chipEdge", "well", "mention"]) if (t[name]) o[name] = t[name];
    return o;
}
