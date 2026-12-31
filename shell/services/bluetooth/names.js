// A Bluetooth device's name made safe to show (services/text/names.js), reading "A Bluetooth device" when nothing is left of it.
.pragma library
.import "../text/names.js" as Clean

const UNNAMED = QT_TRID_NOOP("bluetooth.names.aBluetoothDevice");

function safe(raw) {
    return Clean.safe(raw, qsTrId(UNNAMED));
}

function isolate(raw) {
    return Clean.isolate(raw, qsTrId(UNNAMED));
}

function list(raws) {
    return Clean.list(raws, qsTrId(UNNAMED));
}
