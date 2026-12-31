// What the Wallhaven page says for isla-system's error codes, and the line a finished download or wallpaper change shows.
.pragma library
.import "../i18n/fill.js" as Fill

// A search that failed, in words that say what to do: [first page, next page], by code. `more`: it was the next page, which Try again
// (beside the words) asks for again.
const searchErrors = {
    offline: [
        QT_TRID_NOOP("wallhaven.words.wallhavenCannotBeReachedCheck"),
        QT_TRID_NOOP("wallhaven.words.wallhavenCannotBeReachedCheckThe"),
    ],
    timeout: [
        QT_TRID_NOOP("wallhaven.words.wallhavenTookTooLongTo"),
        QT_TRID_NOOP("wallhaven.words.wallhavenTookTooLongToAnswer"),
    ],
    key: [QT_TRID_NOOP("wallhaven.words.wallhavenRefusedTheApiKey")],
    busy: [
        QT_TRID_NOOP("wallhaven.words.wallhavenAsksToSlowDown"),
        QT_TRID_NOOP("wallhaven.words.wallhavenAsksToSlowDownWait"),
    ],
    helper: [QT_TRID_NOOP("wallhaven.words.islasSystemHelperIsNot")],
    failed: [QT_TRID_NOOP("wallhaven.words.theSearchFailedWaitA"), QT_TRID_NOOP("wallhaven.words.theNextPageFailedTo")],
};

function searchError(code, more) {
    const lines = searchErrors[code] ?? searchErrors.failed;
    return qsTrId(lines[more ? 1 : 0] ?? lines[0]);
}

// A download that failed (the toast).
function downloadError(code) {
    switch (code) {
        case "timeout":
            return qsTrId("wallhaven.words.theDownloadStalledTryAgain");
        case "tooLarge":
            return qsTrId("wallhaven.words.theImageIsOver50");
        case "notImage":
            return qsTrId("wallhaven.words.wallhavenSentSomethingThatIs");
        case "offline":
            return qsTrId("wallhaven.words.wallhavenCannotBeReachedCheckTheConnection");
        case "busy":
            return qsTrId("wallhaven.words.thatWallpaperIsAlreadyDownloading");
        case "unknownId":
            return qsTrId("wallhaven.words.thatResultIsGoneSearch");
        default:
            return qsTrId("wallhaven.words.theDownloadFailedTryAgain");
    }
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return qsTrId("wallhaven.words.thatIsNotAWallhaven");
    return noKeyring();
}

// No Secret Service answers (the key form's standing error).
function noKeyring() {
    return qsTrId("wallhaven.words.noKeyringIsRunningSo");
}

// The toast once the download is the wallpaper of `target` ("" for every one of `outputs`).
function wallpaperSet(target, outputs) {
    if (target !== "") return Fill.fill(qsTrId("wallhaven.words.wallpaperSetOn"), [target]);
    if (outputs === 1) return qsTrId("wallhaven.words.wallpaperSet");
    return outputs === 2
        ? qsTrId("wallhaven.words.wallpaperSetOnBothMonitors")
        : qsTrId("wallhaven.words.wallpaperSetOnAllMonitors");
}
