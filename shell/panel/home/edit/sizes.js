// The widget sizes as the interface names them.
.pragma library

function name(size) {
    // i18n: not text
    if (size === "Wide")
        // i18n: not text
        return qsTr("Wide", "widget size");
    // i18n: not text
    if (size === "Large")
        // i18n: not text
        return qsTr("Large", "widget size");
    return size;
}
