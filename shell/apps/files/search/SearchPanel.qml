// Find in the Desk: recent files, streamed name and content search, and path completion.
import QtQuick
import qs.apps.files

// Find (concept 2) in the Desk's content area. An empty query lists recent
// files; typing searches names (and, with "Inside files", contents) from
// the current folder or the whole home, streaming hits grouped as Best
// match, Folders, Files and Inside files. A query starting with / or ~ is a
// path: the core completes it and Enter or Tab goes there. Up and Down move
// through the hits; once moved, Space previews and Ctrl+C copies the path,
// as the field no longer needs those keys. State and logic live in
// SearchModel; this file composes the views and maps the keys.
Item {
    id: panel

    required property var desk

    readonly property bool wide: width > 720

    function begin(text) {
        bar.text = text;
        bar.focusField();
        bar.cursorPosition = bar.text.length;
        searchModel.run();
    }

    function focusField() {
        bar.focusField();
    }

    function stop() {
        searchModel.stop();
    }

    function move(delta) {
        const row = searchModel.move(delta);
        if (row >= 0)
            list.positionViewAtIndex(row, ListView.Contain);
    }

    // Tab in a path: the field takes the selected completion.
    function completePath() {
        const hit = searchModel.current;
        if (hit) {
            bar.text = Files.tilde(hit.path) + (hit.dir ? "/" : "");
            bar.cursorPosition = bar.text.length;
            searchModel.run();
        }
    }

    // Returns whether the key was handled.
    function handleKey(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        return panel.moveKey(event.key) || panel.actionKey(event.key, ctrl);
    }

    // Escape closes Find; arrows and page keys move the selection.
    function moveKey(key) {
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

    // Enter opens (Ctrl reveals), Tab completes a path; in the list, Space
    // previews and Ctrl+C copies the path.
    function actionKey(key, ctrl) {
        const onHit = searchModel.inList && searchModel.current !== null;
        switch (key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            searchModel.accept(ctrl);
            break;
        case Qt.Key_Tab:
            if (searchModel.pathMode)
                panel.completePath();
            break;
        case Qt.Key_Space:
            if (!onHit)
                return false;
            searchModel.quickLookFiles();
            break;
        case Qt.Key_C:
            if (!ctrl || !onHit)
                return false;
            searchModel.copyPath();
            break;
        default:
            return false;
        }
        return true;
    }

    SearchModel {
        id: searchModel

        desk: panel.desk
        fieldText: bar.text
    }

    QueryBar {
        id: bar

        width: parent.width
        finder: searchModel
        onKeyPressed: event => {
            if (panel.handleKey(event))
                event.accepted = true;
        }
    }

    ResultList {
        id: list

        anchors.top: bar.bottom
        anchors.topMargin: 6
        anchors.bottom: hints.top
        anchors.bottomMargin: 6
        width: panel.wide ? parent.width - card.width - 16 : parent.width
        finder: searchModel
        onFocusRequested: bar.focusField()
    }

    // Preview of the selected hit when there is room for it.
    PreviewCard {
        id: card

        anchors.top: bar.bottom
        anchors.topMargin: 8
        anchors.bottom: hints.top
        anchors.bottomMargin: 8
        anchors.right: parent.right
        width: 300
        visible: panel.wide && searchModel.current !== null
        finder: searchModel
    }

    SearchHints {
        id: hints

        anchors.bottom: parent.bottom
        x: 12
    }
}
