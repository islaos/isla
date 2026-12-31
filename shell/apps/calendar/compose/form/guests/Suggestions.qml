pragma ComponentBehavior: Bound
// The guest autocomplete under the field: "People from Work", up to 3 people (38 px rows), "Invite by email", or a hint when no one matches.
import QtQuick
import qs.services.state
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
            email: qsTrId("calendar.suggestions.inviteByEmail")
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
}
