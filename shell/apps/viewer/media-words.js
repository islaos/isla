// Isla Viewer's error words: the title and line for a native item's error, and the toast for a failed Copy or Edit export.
.pragma library

// [title, line] for an error of ViewImage or ViewVideo.
function errorWords(error, limit, video) {
    const what = video ? "video" : "picture";
    const cant = "This " + what + " can't be shown";
    const words = {
        missing: ["This file is gone", "It was moved or deleted after the folder was read"],
        "not-image": ["Isla can't open this file", "It is not a picture or a video Isla knows"],
        "not-video": ["Isla can't open this file", "It is not a picture or a video Isla knows"],
        "too-large": [
            "This " + what + " is too large (" + limit + ")",
            video
                ? "Isla plays videos up to 7680x4320, 240 fps and 6 hours"
                : "Isla opens pictures up to 16384 pixels a side and 64 megapixels",
        ],
        unsupported: [
            "Isla can't open this format",
            "Pictures: PNG, JPEG, WebP, GIF, AVIF. Videos: H.264, HEVC, VP8, VP9, AV1",
        ],
        damaged: ["This file is damaged or incomplete", "The player could not read it to the end"],
        kernel: ["Isla Viewer needs Landlock", "The system's Landlock is off or older than Linux 6.2"],
        unavailable: ["Isla Viewer's player isn't installed", "Its player or bubblewrap is missing from the system"],
        gpu: [cant, "The graphics card did not take its frames"],
        crashed: [cant, "The player stopped while reading it"],
        timeout: [cant, "The player took too long to answer"],
    };
    return words[error] || [cant, error];
}

// The toast when Copy or Edit (`action` "copy" or "edit") could not
// export the picture: ViewerExport's errors, the picture's own among them
// (the player refused it: the same reason the well gives).
function exportWords(error, action) {
    if (error === "too-large")
        return "This picture is too large to " + action + " (over 64 megapixels or 16384 pixels a side)";
    const not = "This picture can't be " + (action === "copy" ? "copied" : "edited");
    const why = {
        "not-ready": " until it shows",
        "no-runtime": ": Isla has no runtime folder (XDG_RUNTIME_DIR)",
        missing: ": the file is gone",
        "not-image": ": it is not a picture Isla knows",
        unsupported: ": Isla can't open this format",
        kernel: ": Isla Viewer needs Landlock",
        damaged: ": the file is damaged or incomplete",
        crashed: ": the player stopped while reading it",
        timeout: ": the player took too long to answer",
        unavailable: ": the player isn't installed",
        write: ": Isla could not write its copy",
    };
    return not + (why[error] || "");
}
