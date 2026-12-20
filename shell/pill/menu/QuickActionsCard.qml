pragma ComponentBehavior: Bound

// The quick actions card body: sheet, 30 px head and the revealed action rows, with key and hover signals.
import QtQuick
import qs.services.state
import qs.ui

FocusScope {
    id: card

    required property var head
    required property var rows
    property int focusIndex: -1
    property int flashIndex: -1
    property bool shown: false

    signal run(int index)
    signal keyPressed(var event)
    signal hoverChanged(bool hovered)

    // The widest line: the head (padding 12 each side) or a row.
    function widest() {
        let w = headRow.implicitWidth + 24;
        for (let i = 0; i < rowRepeater.count; i++) {
            const it = rowRepeater.itemAt(i);
            if (it)
                w = Math.max(w, it.implicitWidth);
        }
        return w;
    }

    width: Math.max(220, widest() + 12)
    height: column.implicitHeight + 10
    opacity: 0
    scale: 0.86
    transformOrigin: Item.Top
    Keys.onPressed: event => card.keyPressed(event)

    // Island material: the card is a view on the pill, so the sheet.
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.sheet
    }

    Column {
        id: column

        x: 6
        y: 4
        width: parent.width - 12

        Reveal {
            width: parent.width
            height: 30
            implicitWidth: headRow.implicitWidth
            shown: card.shown
            delay: 20
            fromScale: 0.96

            MenuHead {
                id: headRow

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                head: card.head
            }
        }

        Repeater {
            id: rowRepeater

            // A count, so a refresh after a keep row updates the
            // rows in place instead of replaying their reveal.
            model: card.rows.length

            Reveal {
                id: slot

                required property int index

                width: column.width
                height: 34
                implicitWidth: row.implicitWidth
                shown: card.shown
                delay: 50 + index * 35
                fromScale: 0.96

                QuickActionRow {
                    id: row

                    width: parent.width
                    action: card.rows[slot.index] ?? ({})
                    focused: card.focusIndex === slot.index
                    flashing: card.flashIndex === slot.index
                    onTriggered: card.run(slot.index)
                }
            }
        }
    }

    HoverHandler {
        onHoveredChanged: card.hoverChanged(hovered)
    }
}
