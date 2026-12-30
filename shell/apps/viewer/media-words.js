// Isla Viewer's error words: the title and line for a native item's error, and the toast for a failed Copy or Edit export.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// [title, line] for an error of ViewImage or ViewVideo.
function errorWords(error, limit, video) {
    const cant = video ? qsTr("This video can't be shown") : qsTr("This picture can't be shown");
    const unknown = [qsTr("Isla can't open this file"), qsTr("It is not a picture or a video Isla knows")];
    const words = {
        missing: [qsTr("This file is gone"), qsTr("It was moved or deleted after the folder was read")],
        "not-image": unknown,
        "not-video": unknown,
        "too-large": tooLarge(limit, video),
        unsupported: [
            qsTr("Isla can't open this format"),
            qsTr("Pictures: PNG, JPEG, WebP, GIF, AVIF. Videos: H.264, HEVC, VP8, VP9, AV1"),
        ],
        damaged: [qsTr("This file is damaged or incomplete"), qsTr("The player could not read it to the end")],
        kernel: [qsTr("Isla Viewer needs Landlock"), qsTr("The system's Landlock is off or older than Linux 6.2")],
        unavailable: [
            qsTr("Isla Viewer's player isn't installed"),
            qsTr("Its player or bubblewrap is missing from the system"),
        ],
        gpu: [cant, qsTr("The graphics card did not take its frames")],
        crashed: [cant, qsTr("The player stopped while reading it")],
        timeout: [cant, qsTr("The player took too long to answer")],
    };
    return words[error] || [cant, error];
}

function tooLarge(limit, video) {
    if (video)
        return [
            qsTr("This video is too large (%1)").arg(limit),
            qsTr("Isla plays videos up to 7680x4320, 240 fps and 6 hours"),
        ];
    return [
        qsTr("This picture is too large (%1)").arg(limit),
        qsTr("Isla opens pictures up to 16384 pixels a side and 64 megapixels"),
    ];
}

// The toast when Copy or Edit (`action` "copy" or "edit") could not
// export the picture: ViewerExport's errors, the picture's own among them
// (the player refused it: the same reason the well gives).
function exportWords(error, action) {
    const copy = action === "copy";
    if (error === "too-large")
        return copy
            ? qsTr("This picture is too large to copy (over 64 megapixels or 16384 pixels a side)")
            : qsTr("This picture is too large to edit (over 64 megapixels or 16384 pixels a side)");
    if (error === "not-ready")
        return copy
            ? qsTr("This picture can't be copied until it shows")
            : qsTr("This picture can't be edited until it shows");
    const not = copy ? qsTr("This picture can't be copied") : qsTr("This picture can't be edited");
    const why = reason(error);
    return why === "" ? not : Fill.fill(qsTr("%1: %2"), [not, why]);
}

function reason(error) {
    const why = {
        "no-runtime": qsTr("Isla has no runtime folder (XDG_RUNTIME_DIR)"),
        missing: qsTr("the file is gone"),
        "not-image": qsTr("it is not a picture Isla knows"),
        unsupported: qsTr("Isla can't open this format"),
        kernel: qsTr("Isla Viewer needs Landlock"),
        damaged: qsTr("the file is damaged or incomplete"),
        crashed: qsTr("the player stopped while reading it"),
        timeout: qsTr("the player took too long to answer"),
        unavailable: qsTr("the player isn't installed"),
        write: qsTr("Isla could not write its copy"),
    };
    return why[error] || "";
}
