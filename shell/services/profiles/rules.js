// What a device profile holds, and which writes put it on the devices: what is captured, their order, what is skipped.
.pragma library

// A profile never touches the microphone's mute (privacy), nor who is in charge of the mouse's memory.
const excluded = ["micMute", "onboardProfile"];
// A game mode brings its own, and a write of gamma turns an FPS, RTS or Racing mode off.
const takenByMode = ["gamma", "overdrive", "contrast"];
const gains = ["redGain", "greenGain", "blueGain"];
const first = ["gameMode", "colorPreset"];

function valueOf(control) {
    return control.kind === "bands" ? control.values : control.value;
}

function same(a, b) {
    return Array.isArray(a) && Array.isArray(b) ? a.length === b.length && a.every((v, i) => v === b[i]) : a === b;
}

// { key: controls by id } -> { key: { id: value } } of every answered control.
function capture(targets) {
    const out = {};
    for (const key in targets) {
        const values = {};
        for (const id in targets[key]) {
            const value = valueOf(targets[key][id]);
            if (!excluded.includes(id) && value !== undefined && value !== null) values[id] = value;
        }
        if (Object.keys(values).length > 0) out[key] = values;
    }
    return out;
}

// Whether a saved value still means something beside the others saved with it.
function counts(values, id) {
    if (excluded.includes(id)) return false;
    if (values.gameMode !== undefined && values.gameMode !== "off" && takenByMode.includes(id)) return false;
    return !gains.includes(id) || values.colorPreset === undefined || values.colorPreset === "user";
}

function order(ids) {
    const rank = (id) => (first.includes(id) ? first.indexOf(id) : first.length);
    return ids.slice().sort((a, b) => rank(a) - rank(b));
}

function stale(id, mode, preset) {
    return (mode && takenByMode.includes(id)) || (preset && (id === "brightness" || gains.includes(id)));
}

// Where one value goes: written, skipped or left alone.
function planValue(write, control, again, out) {
    if (control && !again && same(valueOf(control), write.value)) return;
    const usable = control !== undefined && control.blockedBy === undefined;
    (usable ? out.writes : out.skipped).push(write);
}

// One device's writes, into `out`. Changing the game mode or the preset moves other values, so those go even if they read the same now.
function planOne(key, wanted, controls, out) {
    const moves = (id) =>
        wanted[id] !== undefined && controls[id] !== undefined && !same(valueOf(controls[id]), wanted[id]);
    const mode = moves("gameMode");
    const preset = moves("colorPreset");
    for (const id of order(Object.keys(wanted)).filter((i) => counts(wanted, i)))
        planValue({ key: key, id: id, value: wanted[id] }, controls[id], stale(id, mode, preset), out);
}

// -> { writes: [{key, id, value}], skipped: [{key, id}] }; a device that is not there is skipped whole (id "").
function plan(values, targets) {
    const out = { writes: [], skipped: [] };
    for (const key in values) {
        if (targets[key]) planOne(key, values[key], targets[key], out);
        else out.skipped.push({ key: key, id: "" });
    }
    return out;
}

// False once a value the profile set reads differently.
function matches(values, targets) {
    return Object.keys(values).every((key) =>
        Object.keys(values[key]).every((id) => {
            const control = targets[key]?.[id];
            return (
                !control ||
                control.blockedBy !== undefined ||
                !counts(values[key], id) ||
                same(valueOf(control), values[key][id])
            );
        })
    );
}
