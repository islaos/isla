// `isla-night status`: the state in stable English, for scripts, whatever language the page shows.
.pragma library

// `light` is NightLight: active, until, nextOn, schedule, untilText, nextText.
function state(light) {
    if (light.active)
        return light.until > 0 ? "On until " + light.untilText : "On";
    if (light.nextOn <= 0)
        return "Off";
    return (light.schedule === "sun" ? "Turns on at sunset, " : "Turns on at ") + light.nextText;
}
