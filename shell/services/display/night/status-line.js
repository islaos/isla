// `isla-night status`: the state in stable English, for scripts, whatever language the page shows.
.pragma library

// `light` is NightLight: active, until, nextOn, schedule, untilText, nextText.
function state(light) {
    if (light.active) return light.until > 0 ? "On until " + light.untilText : "On"; // i18n: not text
    if (light.nextOn <= 0) return "Off"; // i18n: not text
    return (light.schedule === "sun" ? "Turns on at sunset, " : "Turns on at ") + light.nextText; // i18n: not text
}
