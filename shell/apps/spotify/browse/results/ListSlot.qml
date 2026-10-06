pragma ComponentBehavior: Bound

// One slot of the browser list: places a row at its top and draws it by kind (header, item, cards, note, hero).
import QtQuick
import qs.apps.spotify
import qs.services.state
import "../selection.js" as Selection

Item {
    id: slot

    required property var modelData
    required property int index
    required property ResultList list

    readonly property ResultRow itemRow: itemLoader.item as ResultRow
    readonly property string kind: modelData.kind

    y: list.tops[index] !== undefined ? list.tops[index] : 0
    width: list.width
    height: Selection.heightOf(modelData)
    z: itemRow && itemRow.lifted ? 3 : 0

    // Section header: 700 12/16 ink dim on the art's left edge, a note at the right.
    Loader {
        anchors.fill: parent
        active: slot.kind === "header"

        sourceComponent: Item {
            Text {
                x: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 7
                width: parent.width - x - (side.visible ? side.implicitWidth + 22 : 10)
                elide: Text.ElideRight
                text: slot.modelData.title || ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                height: 16
                verticalAlignment: Text.AlignVCenter
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Text {
                id: side

                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 7
                visible: text !== ""
                text: slot.modelData.side || ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                height: 16
                verticalAlignment: Text.AlignVCenter
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    Loader {
        id: itemLoader

        anchors.fill: parent
        active: Selection.selectable([slot.modelData], 0)

        sourceComponent: ResultRow {
            row: slot.modelData
            index: slot.index
            selected: slot.list.selected === slot.index
            byKeyboard: slot.list.byKeyboard
            playing: slot.list.isPlaying(slot.modelData)
            paused: !Spotify.isPlaying
            queued: slot.modelData.inQueue === undefined && slot.list.queuedUris.indexOf(slot.modelData.uri) >= 0
            shift: slot.list.shiftOf(slot.index)
            lifted: slot.list.dragIndex === slot.index
            dragDy: slot.list.dragDy
            collapsing: slot.list.removing === slot.index
            onHovered: i => slot.list.hovered(i)
            onPicked: i => slot.list.picked(i)
            onOpened: i => slot.list.opened(i)
            onRemoved: slot.list.removeAt(slot.index)
            onDragMoved: dy => {
                slot.list.dragIndex = slot.index;
                slot.list.dragDy = dy;
            }
            onDragDropped: slot.list.drop()
        }
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "cards"

        sourceComponent: CardsRow {
            items: slot.modelData.items || []
            onPicked: card => slot.list.cardPicked(card)
        }
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "note"

        sourceComponent: NoteRow {
            glyph: slot.modelData.glyph || "info"
            title: slot.modelData.title || ""
            text: slot.modelData.text || ""
        }
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "hero"
        sourceComponent: slot.list.heroComponent
    }
}
