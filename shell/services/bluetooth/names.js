// A Bluetooth device's name made safe to show (services/text/names.js), reading "A Bluetooth device" when nothing is left of it.
.pragma library
.import "../text/names.js" as Clean

const UNNAMED = "A Bluetooth device";

function safe(raw) {
    return Clean.safe(raw, UNNAMED);
}

function isolate(raw) {
    return Clean.isolate(raw, UNNAMED);
}

function list(raws) {
    return Clean.list(raws, UNNAMED);
}
