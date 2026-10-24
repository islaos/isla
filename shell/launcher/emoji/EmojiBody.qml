pragma ComponentBehavior: Bound

// The launcher's emoji mode (: first): an 8 column grid of the emoji whose names match, the selected one's name, and Enter to paste it.
import QtQuick
import qs.launcher.parts
import qs.services.clipboard
import qs.services.launcher
import qs.services.state
import qs.ui.motion

// HANDOFF slice 12: 8 columns, gap 8, cells 60 high, radius 16, `raised`,
// the emoji 28; the selected cell has a 2 px accent ring inside. Footer:
// the selected emoji's name and "Enter pastes, Shift+Enter copies only".
// The list is read the first time this mode opens (Emoji); four rows show,
// the rest scroll.
LauncherBody {
    id: body

    readonly property var results: Emoji.results
    readonly property int columns: 8
    readonly property int pitch: 68
    readonly property int rows: Math.min(Math.ceil(results.length / columns), 4)
    readonly property bool empty: Emoji.ready && results.length === 0
    readonly property real gridHeight: rows > 0 ? rows * pitch - 8 : 0
    contentHeight: Emoji.missing || empty ? note.implicitHeight : rows > 0 ? gridHeight + 12 + footer.height : 0
    property int selected: 0

    function move(delta) {
        if (results.length === 0)
            return;
        selected = Math.max(0, Math.min(results.length - 1, selected + delta));
        grid.positionViewAtIndex(selected, GridView.Contain);
    }

    function activate(copyOnly) {
        const item = results[selected];
        if (!item)
            return;
        if (copyOnly)
            Clipboard.copyText(item.e, () => IslaState.closeLauncher());
        else
            Clipboard.pasteText(item.e);
    }

    onQueryChanged: Emoji.search(query)
    Component.onCompleted: Emoji.search(query)
    onResultsChanged: {
        selected = 0;
        grid.positionViewAtBeginning();
    }

    GridView {
        id: grid

        width: parent.width + 8
        height: body.gridHeight
        cellWidth: width / body.columns
        cellHeight: body.pitch
        model: body.results
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: cell

            required property var modelData
            required property int index

            width: grid.cellWidth - 8
            height: 60
            radius: 16
            color: Theme.raised

            HoverFill {
                radius: 16
                color: Theme.fill
                on: mouse.hot && !mouse.pressed && cell.index !== body.selected
            }

            Text {
                anchors.centerIn: parent
                text: cell.modelData.e
                font.pixelSize: 28
                renderType: Theme.textRendering
            }

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: "transparent"
                border.width: 2
                border.color: Theme.accent
                visible: cell.index === body.selected
            }

            MotionArea {
                id: mouse

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onMoved: body.selected = cell.index
                onClicked: {
                    body.selected = cell.index;
                    body.activate(false);
                }
            }
        }
    }

    Item {
        id: footer

        y: body.gridHeight + 12
        width: parent.width
        height: 24
        visible: body.rows > 0

        Text {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: keys.x - 12 - x
            elide: Text.ElideRight
            text: body.results[body.selected] ? body.results[body.selected].n : ""
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        KeyHint {
            id: keys

            x: parent.width - width - 4
            anchors.verticalCenter: parent.verticalCenter
            keys: [["Enter", "pastes"], ["Shift+Enter", "copies only"]]
        }
    }

    Note {
        id: note

        width: parent.width
        visible: Emoji.missing || body.empty
        text: Emoji.missing ? "The emoji list is missing: ISLA_EMOJI_TEST names no file." : "No emoji match \u201c" + body.query + "\u201d."
    }
}
