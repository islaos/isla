pragma ComponentBehavior: Bound

// The launcher's emoji mode (: first): an 8 column grid of the emoji whose names match, the selected one's name, and Enter to paste it.
import QtQuick
import qs.launcher.parts
import qs.services.clipboard
import qs.services.launcher
import qs.services.state
import qs.ui.motion
import qs.ui.scroll

// HANDOFF slice 12: 8 columns, gap 8, cells 60 high, radius 16, `raised`,
// the emoji 28; the selected cell has a 2 px accent ring inside. Footer:
// the selected emoji's name and "Enter pastes, Shift+Enter copies only".
// The list is read the first time this mode opens (Emoji); four rows show,
// the rest scroll.
LauncherBody {
    id: body

    // Isla.Emoji's EmojiModel (roles emoji and name), null when unavailable.
    readonly property var results: Emoji.model
    readonly property int count: results ? results.count : 0
    readonly property int columns: 8
    readonly property int pitch: 68
    readonly property int rows: Math.min(Math.ceil(count / columns), 4)
    readonly property bool empty: Emoji.ready && count === 0
    readonly property bool noted: Emoji.unavailable || Emoji.missing || empty
    readonly property real gridHeight: rows > 0 ? rows * pitch - 8 : 0
    contentHeight: noted ? note.implicitHeight : rows > 0 ? gridHeight + 12 + footer.height : 0
    property int selected: 0

    function move(delta) {
        if (count === 0)
            return;
        selected = Math.max(0, Math.min(count - 1, selected + delta));
        grid.positionViewAtIndex(selected, GridView.Contain);
    }

    function activate(copyOnly) {
        const emoji = results ? results.emojiAt(selected) : "";
        if (emoji === "")
            return;
        if (copyOnly)
            Clipboard.copyText(emoji, () => IslaState.closeLauncher());
        else
            Clipboard.pasteText(emoji);
    }

    onQueryChanged: Emoji.search(query)
    Component.onCompleted: Emoji.search(query)

    Connections {
        target: body.results

        function onRowsChanged() {
            body.selected = 0;
            grid.positionViewAtBeginning();
        }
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

            required property string emoji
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
                text: cell.emoji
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

        EdgeScroll {
            edge: body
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
            // results.count notifies on every new result, even of the same size.
            text: body.results && body.results.count > 0 ? body.results.nameAt(body.selected) : ""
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
        visible: body.noted
        text: Emoji.unavailable ? "Emoji search is unavailable: the Isla.Emoji module is missing." : Emoji.missing ? "The emoji list is missing: ISLA_EMOJI_TEST names no file." : "No emoji match \u201c" + body.query + "\u201d."
    }
}
