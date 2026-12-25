// Find's key map: which keys move the selection, open, complete, preview or copy.

// Escape closes Find; arrows and page keys move the selection. Returns
// whether the key was handled.
function moveKey(panel, key) {
    switch (key) {
        case Qt.Key_Escape:
            panel.desk.closeSearch();
            break;
        case Qt.Key_Up:
            panel.move(-1);
            break;
        case Qt.Key_Down:
            panel.move(1);
            break;
        case Qt.Key_PageUp:
            panel.move(-8);
            break;
        case Qt.Key_PageDown:
            panel.move(8);
            break;
        default:
            return false;
    }
    return true;
}

// Space previews and Ctrl+C copies the path, only with the keyboard in the
// list on a hit. Returns whether the key was handled.
function listKey(model, key, ctrl) {
    if (!model.inList || model.current === null) return false;
    if (key === Qt.Key_Space) model.quickLookFiles();
    else if (key === Qt.Key_C && ctrl) model.copyPath();
    else return false;
    return true;
}

// Enter opens (Ctrl reveals), Tab completes a path; in the list, Space
// previews and Ctrl+C copies the path. Returns whether the key was handled.
function actionKey(panel, model, key, ctrl) {
    if (key === Qt.Key_Return || key === Qt.Key_Enter) model.accept(ctrl);
    else if (key === Qt.Key_Tab && model.pathMode) panel.completePath();
    else if (key === Qt.Key_Tab) return true;
    else return listKey(model, key, ctrl);
    return true;
}
