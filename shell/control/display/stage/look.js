// What each answered control does to the illustration: the opacity of its layers, by name.
.pragma library

function value(controls, id, fallback) {
    const control = controls[id];
    return control && control.value !== null ? control.value : fallback;
}

// A choice's place among its choices, 0 when absent.
function level(controls, id) {
    const control = controls[id];
    return control ? Math.max(0, control.choices.indexOf(control.value)) : 0;
}

// How much the dark corner is lifted; below 0 it is crushed.
function lift(controls) {
    const shadow = controls.shadowControl ? ((value(controls, "shadowControl", 30) - 30) / 70) * 0.6 : 0;
    const gamma = controls.gamma ? (value(controls, "gamma", 0) / Math.max(1, controls.gamma.max)) * 0.32 : 0;
    return shadow + gamma;
}

function gains(controls) {
    if (value(controls, "colorPreset", "user") !== "user") return { red: 0, green: 0 };
    const r = value(controls, "redGain", 50),
        g = value(controls, "greenGain", 50),
        b = value(controls, "blueGain", 50);
    return { red: Math.max(0, ((r - b) / 100) * 0.6), green: Math.max(0, ((g - (r + b) / 2) / 100) * 0.6) };
}

function layers(controls, brightness) {
    const up = lift(controls),
        tint = gains(controls);
    const vivid = controls.gameColor
        ? 0.25 + (value(controls, "gameColor", 0) / Math.max(1, controls.gameColor.max)) * 0.75
        : 1;
    return {
        lifted: Math.min(1, Math.max(0, up) * 1.4),
        crushed: Math.max(0, -up),
        vivid: vivid,
        warm: [0, 0.1, 0.2, 0.32][level(controls, "lowBlue")],
        cool: { k7500: 0.08, k9300: 0.16 }[value(controls, "colorPreset", "")] ?? 0,
        red: tint.red,
        green: tint.green,
        dim: (100 - brightness) / 220,
        flat: Math.max(0, (50 - value(controls, "contrast", 50)) / 100),
    };
}
