// The status line's hints about the view: the other view's key, and the zoom of the list's previews.
.pragma library

function viewHints(grid, zoomable) {
    const hints = [grid ? { keys: ["Ctrl", "2"], text: "List" } : { keys: ["Ctrl", "1"], text: "Grid" }];
    if (zoomable) hints.push({ keys: ["Ctrl", "+"], text: "Zoom" });
    return hints;
}
