pragma ComponentBehavior: Bound
// The guest autocomplete under the field: "People from Work", up to 3 people (38 px rows), "Invite by email", or a hint when no one matches.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../../glyphs.js" as G

Rectangle {
    id: list

    property string label
    property var people: []
    // The typed address when it looks like one and nobody matches.
    property string byEmail
    property string none

    signal picked(var person)

    implicitHeight: column.implicitHeight + 12
    radius: 14
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border

    Column {
        id: column

        x: 6
        y: 6
        width: parent.width - 12
        spacing: 2

        Text {
            leftPadding: 8
            topPadding: 2
            bottomPadding: 4
            text: list.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Repeater {
            model: list.people

            SuggestionRow {
                required property var modelData
                required property int index

                width: column.width
                name: modelData.name
                email: modelData.email
                lit: index === 0
                onClicked: list.picked(modelData)
            }
        }
        SuggestionRow {
            visible: list.byEmail !== ""
            width: column.width
            name: list.byEmail
            email: "Invite by email"
            glyph: G.email
            lit: true
            onClicked: list.picked({
                name: list.byEmail,
                email: list.byEmail
            })
        }
        Text {
            visible: list.people.length === 0 && list.byEmail === ""
            width: parent.width
            leftPadding: 8
            bottomPadding: 6
            text: list.none
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    component SuggestionRow: Rectangle {
        id: row

        property string name
        property string email
        property string glyph
        property bool lit: false

        signal clicked

        height: Math.max(38, texts.implicitHeight + 8)
        radius: 10
        color: lit || mouse.containsMouse ? Theme.fillHover : "transparent"

        Avatar {
            id: avatar

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: row.glyph === ""
            name: row.name
            size: 22
        }
        Glyph {
            x: 8
            width: 22
            anchors.verticalCenter: parent.verticalCenter
            visible: row.glyph !== ""
            text: row.glyph
            size: 16
            color: Theme.inkDim
        }
        Column {
            id: texts

            x: 40
            width: parent.width - 48
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: row.name
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                text: row.email
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.clicked()
        }
    }
}
