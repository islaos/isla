pragma ComponentBehavior: Bound

// One item of the Agenda card's list: a section line, a fold line, the now line, a note, a row, a peek or the loading skeleton, plus its piece of an overlap bracket.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state

// Section: padding 6 10 4, 12 px, title bold ink dim, note faint on the
// right. `inset` is the bars' x (60 with the 40 px time column). Fold line:
// 24 tall, text at the inset, 12 px faint (ink on hover). Now line: 2 px
// danger from 6 px left of the inset to 8 px short of the end, an 8 px dot
// centred on its start, 4 px above and below. Note: 28 tall, at the inset.
Item {
    id: holder

    required property var modelData
    property string focusId: ""
    property bool focusShown: false
    property real timeWidth: 40

    signal toggled(string id)
    signal unfolded(string which)
    signal answered(string id, string response)

    readonly property string kind: modelData.kind
    readonly property real inset: 20 + timeWidth

    width: parent ? parent.width : 0
    implicitHeight: loader.item ? (loader.item as Item).implicitHeight : 0

    Loader {
        id: loader

        width: parent.width
        sourceComponent: {
            switch (holder.kind) {
            case "section":
                return sectionLine;
            case "more":
                return moreLine;
            case "now":
                return nowLine;
            case "note":
                return noteLine;
            case "row":
                return row;
            case "peek":
                return peek;
            case "skeleton":
                return skeleton;
            }
            return null;
        }
    }

    Bracket {
        x: holder.inset - 7
        part: holder.modelData.bracket || ""
    }

    Component {
        id: sectionLine

        Item {
            // Padding 6 10 4 around a 12 px line box (14, scaled with the text).
            implicitHeight: 10 + Theme.fs(14)

            CalText {
                id: title

                x: 10
                y: 6
                size: 12
                bold: true
                color: Theme.inkDim
                text: holder.modelData.title
            }
            CalText {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.baseline: title.baseline
                size: 12
                color: Theme.inkFaint
                text: holder.modelData.note
            }
        }
    }

    Component {
        id: moreLine

        Item {
            implicitHeight: Math.max(24, more.implicitHeight + 8)

            CalText {
                id: more

                x: holder.inset
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                color: hover.containsMouse ? Theme.ink : Theme.inkFaint
                text: holder.modelData.text
            }
            MouseArea {
                id: hover

                width: more.x + more.implicitWidth + 10
                height: parent.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: holder.unfolded(holder.modelData.which)
            }
        }
    }

    Component {
        id: nowLine

        Item {
            implicitHeight: 10

            Rectangle {
                x: holder.inset - 6
                y: 4
                width: parent.width - x - 8
                height: 2
                color: Theme.danger
            }
            Rectangle {
                x: holder.inset - 10
                y: 1
                width: 8
                height: 8
                radius: 4
                color: Theme.danger
            }
        }
    }

    Component {
        id: noteLine

        Item {
            implicitHeight: Math.max(28, noteText.implicitHeight + 12)

            CalText {
                id: noteText

                x: holder.inset
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                color: Theme.inkFaint
                text: holder.modelData.text
            }
        }
    }

    Component {
        id: row

        AgendaRow {
            item: holder.modelData
            timeWidth: holder.timeWidth
            focused: holder.focusShown && holder.focusId === holder.modelData.event.id
            onToggled: holder.toggled(holder.modelData.event.id)
        }
    }

    Component {
        id: peek

        AgendaPeek {
            item: holder.modelData
            inset: holder.inset
            onAnswered: response => holder.answered(holder.modelData.event.id, response)
        }
    }

    Component {
        id: skeleton

        SkeletonRows {}
    }
}
