pragma ComponentBehavior: Bound

// A message's head: avatar, sender and date; collapsed, its snippet on the same line; open, "to ..." with the full From, To, Cc and Date a click away.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import "../mail-format.js" as F
import "../kit/glyphs.js" as G

Item {
    id: head

    required property var message
    required property date now
    property bool expanded: false
    property bool details: false
    readonly property var m: message

    // A click on a collapsed head opens the message; on an open one, folds it.
    signal toggled

    implicitHeight: expanded ? column.y + column.implicitHeight + 4 : 44

    MotionArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: head.toggled()
    }

    Avatar {
        id: face

        x: 2
        y: head.expanded ? 6 : 8
        size: head.expanded ? 34 : 28
        person: head.m.from
    }

    Text {
        id: date

        anchors.right: parent.right
        anchors.rightMargin: 4
        y: head.expanded ? 8 : 15
        text: F.messageDate(head.m.date, head.now)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        id: line

        anchors.left: face.right
        anchors.leftMargin: 10
        anchors.right: date.left
        anchors.rightMargin: 10
        y: head.expanded ? 6 : 13
        spacing: 8

        Text {
            id: sender

            width: Math.min(implicitWidth, line.width)
            text: F.name(head.m.from)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13.5)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: Math.max(0, line.width - sender.width - 8)
            text: head.expanded ? (head.m.from && head.m.from.email ? head.m.from.email : "") : (head.m.snippet || "")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(head.expanded ? 12 : 13)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Column {
        id: column

        anchors.left: line.left
        anchors.right: parent.right
        y: 26
        visible: head.expanded
        spacing: 2

        Row {
            spacing: 2

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "to " + (F.recipients((head.m.to || []).concat(head.m.cc || [])) || "undisclosed recipients")
                textFormat: Text.PlainText
                width: Math.min(implicitWidth, column.width - 30)
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 22
                dim: true
                glyph: head.details ? G.chevronUp : G.chevronDown
                glyphSize: 13
                label: head.details ? "Hide details" : "Show details"
                onClicked: head.details = !head.details
            }
        }
        Grid {
            visible: head.details
            columns: 2
            columnSpacing: 10
            rowSpacing: 3
            topPadding: 4

            Repeater {
                model: head.details ? [["From", F.full(head.m.from)], ["To", (head.m.to || []).map(F.full).join(", ")], ["Cc", (head.m.cc || []).map(F.full).join(", ")], ["Date", F.messageDate(head.m.date, head.now)]].filter(r => r[1] !== "").reduce((a, r) => a.concat(r), []) : []

                Text {
                    id: cell

                    required property string modelData
                    required property int index

                    width: cell.index % 2 ? column.width - 50 : 40
                    text: cell.modelData
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: cell.index % 2 ? Theme.ink : Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
