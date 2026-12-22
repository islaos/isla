// A Bluetooth device's name made safe to show (services/text/names.js), reading "A Bluetooth device" when nothing is left of it.
.pragma library
.import "../text/names.js" as Clean

const UNNAMED = QT_TR_NOOP("A Bluetooth device");

function safe(raw) {
    return Clean.safe(raw, qsTr(UNNAMED));
}

function isolate(raw) {
    return Clean.isolate(raw, qsTr(UNNAMED));
}

function list(raws) {
    return Clean.list(raws, qsTr(UNNAMED));
}
