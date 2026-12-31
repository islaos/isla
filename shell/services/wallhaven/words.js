// What the Wallhaven page says for isla-system's error codes, and the line a finished download or wallpaper change shows.
.pragma library
.import "../i18n/fill.js" as Fill

// A search that failed, in words that say what to do: [first page, next page], by code. `more`: it was the next page, which Try again
// (beside the words) asks for again.
const searchErrors = {
    offline: [
        QT_TR_NOOP("Wallhaven cannot be reached. Check the connection, then search again."),
        QT_TR_NOOP("Wallhaven cannot be reached. Check the connection, then try again."),
    ],
    timeout: [
        QT_TR_NOOP("Wallhaven took too long to answer. Wait a moment, then search again."),
        QT_TR_NOOP("Wallhaven took too long to answer. Wait a moment, then try again."),
    ],
    key: [QT_TR_NOOP("Wallhaven refused the API key. Change it with the key button, or remove it.")],
    busy: [
        QT_TR_NOOP("Wallhaven asks to slow down. Wait a minute, then search again."),
        QT_TR_NOOP("Wallhaven asks to slow down. Wait a minute, then try again."),
    ],
    helper: [QT_TR_NOOP("Isla's system helper is not running, so Wallhaven cannot be searched.")],
    failed: [
        QT_TR_NOOP("The search failed. Wait a moment, then search again."),
        QT_TR_NOOP("The next page failed to load. Wait a moment, then try again."),
    ],
};

function searchError(code, more) {
    const lines = searchErrors[code] ?? searchErrors.failed;
    return qsTr(lines[more ? 1 : 0] ?? lines[0]);
}

// A download that failed (the toast).
function downloadError(code) {
    switch (code) {
        case "timeout":
            return qsTr("The download stalled. Try again.");
        case "tooLarge":
            return qsTr("The image is over 50 MB, so it was not saved.");
        case "notImage":
            return qsTr("Wallhaven sent something that is not an image, so it was not saved.");
        case "offline":
            return qsTr("Wallhaven cannot be reached. Check the connection.");
        case "busy":
            return qsTr("That wallpaper is already downloading.");
        case "unknownId":
            return qsTr("That result is gone. Search again.");
        default:
            return qsTr("The download failed. Try again.");
    }
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return qsTr("That is not a Wallhaven API key: it has letters and digits only.");
    return noKeyring();
}

// No Secret Service answers (the key form's standing error).
function noKeyring() {
    return qsTr("No keyring is running, so the key can't be saved.");
}

// The toast once the download is the wallpaper of `target` ("" for every one of `outputs`).
function wallpaperSet(target, outputs) {
    if (target !== "") return Fill.fill(qsTr("Wallpaper set on %1"), [target]);
    if (outputs === 1) return qsTr("Wallpaper set");
    return outputs === 2 ? qsTr("Wallpaper set on both monitors") : qsTr("Wallpaper set on all monitors");
}
