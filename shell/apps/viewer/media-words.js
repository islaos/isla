// Isla Viewer's error words: the title and line for a native item's error, and the toast for a failed Copy or Edit export.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// [title, line] for an error of ViewImage or ViewVideo.
function errorWords(error, limit, video) {
    const cant = video
        ? qsTrId("viewer.mediaWords.thisVideoCantBeShown")
        : qsTrId("viewer.mediaWords.thisPictureCantBeShown");
    const unknown = [qsTrId("viewer.mediaWords.islaCantOpenThisFile"), qsTrId("viewer.mediaWords.itIsNotAPicture")];
    const words = {
        missing: [qsTrId("viewer.mediaWords.thisFileIsGone"), qsTrId("viewer.mediaWords.itWasMovedOrDeleted")],
        "not-image": unknown,
        "not-video": unknown,
        "too-large": tooLarge(limit, video),
        unsupported: [
            qsTrId("viewer.mediaWords.islaCantOpenThisFormat"),
            qsTrId("viewer.mediaWords.picturesPngJpegWebpGif"),
        ],
        damaged: [qsTrId("viewer.mediaWords.thisFileIsDamagedOr"), qsTrId("viewer.mediaWords.thePlayerCouldNotRead")],
        kernel: [
            qsTrId("viewer.mediaWords.islaViewerNeedsLandlock"),
            qsTrId("viewer.mediaWords.theSystemsLandlockIsOff"),
        ],
        unavailable: [
            qsTrId("viewer.mediaWords.islaViewersPlayerIsntInstalled"),
            qsTrId("viewer.mediaWords.itsPlayerOrBubblewrapIs"),
        ],
        gpu: [cant, qsTrId("viewer.mediaWords.theGraphicsCardDidNot")],
        crashed: [cant, qsTrId("viewer.mediaWords.thePlayerStoppedWhileReading")],
        timeout: [cant, qsTrId("viewer.mediaWords.thePlayerTookTooLong")],
    };
    return words[error] || [cant, error];
}

function tooLarge(limit, video) {
    if (video)
        return [
            qsTrId("viewer.mediaWords.thisVideoIsTooLarge").arg(limit),
            qsTrId("viewer.mediaWords.islaPlaysVideosUpTo"),
        ];
    return [
        qsTrId("viewer.mediaWords.thisPictureIsTooLarge").arg(limit),
        qsTrId("viewer.mediaWords.islaOpensPicturesUpTo"),
    ];
}

// The toast when Copy or Edit (`action` "copy" or "edit") could not
// export the picture: ViewerExport's errors, the picture's own among them
// (the player refused it: the same reason the well gives).
function exportWords(error, action) {
    const copy = action === "copy";
    if (error === "too-large")
        return copy
            ? qsTrId("viewer.mediaWords.thisPictureIsTooLargeTo")
            : qsTrId("viewer.mediaWords.thisPictureIsTooLargeToEdit");
    if (error === "not-ready")
        return copy
            ? qsTrId("viewer.mediaWords.thisPictureCantBeCopied")
            : qsTrId("viewer.mediaWords.thisPictureCantBeEdited");
    const not = copy
        ? qsTrId("viewer.mediaWords.thisPictureCantBeCopied2")
        : qsTrId("viewer.mediaWords.thisPictureCantBeEdited2");
    const why = reason(error);
    return why === "" ? not : Fill.fill(qsTrId("viewer.mediaWords.text"), [not, why]);
}

function reason(error) {
    const why = {
        "no-runtime": qsTrId("viewer.mediaWords.islaHasNoRuntimeFolder"),
        missing: qsTrId("viewer.mediaWords.theFileIsGone"),
        "not-image": qsTrId("viewer.mediaWords.itIsNotAPictureIsla"),
        unsupported: qsTrId("viewer.mediaWords.islaCantOpenThisFormat"),
        kernel: qsTrId("viewer.mediaWords.islaViewerNeedsLandlock"),
        damaged: qsTrId("viewer.mediaWords.theFileIsDamagedOr"),
        crashed: qsTrId("viewer.mediaWords.thePlayerStoppedWhileReadingIt"),
        timeout: qsTrId("viewer.mediaWords.thePlayerTookTooLongTo"),
        unavailable: qsTrId("viewer.mediaWords.thePlayerIsntInstalled"),
        write: qsTrId("viewer.mediaWords.islaCouldNotWriteIts"),
    };
    return why[error] || "";
}
