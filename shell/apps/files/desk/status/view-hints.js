// The status line's hints about the view: the other view's key, and the zoom of the list's previews.
.pragma library

function viewHints(grid, zoomable) {
    const ctrl = "Ctrl"; // i18n: not text
    const hints = [
        grid
            ? { keys: [ctrl, "2"], text: qsTrId("files.viewHints.list") }
            : { keys: [ctrl, "1"], text: qsTrId("files.viewHints.grid") },
    ];
    if (zoomable) hints.push({ keys: [ctrl, "+"], text: qsTrId("files.viewHints.zoom") });
    return hints;
}
