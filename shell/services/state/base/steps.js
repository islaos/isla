// Stepping a size through a ladder of values: the interface size and the web apps' zoom (IslaState).
.pragma library

// The value a step "in" (up) or "out" (down) from `value` among `steps`
// (ascending), held at the ends; `reset` for "reset". A value between two
// steps goes to the nearer one in that direction.
function stepped(steps, value, step, reset) {
    if (step === "reset")
        return reset;
    if (step === "in") {
        const above = steps.find(s => s > value + 0.001);
        return above === undefined ? steps[steps.length - 1] : above;
    }
    const below = steps.filter(s => s < value - 0.001);
    return below.length === 0 ? steps[0] : below[below.length - 1];
}
