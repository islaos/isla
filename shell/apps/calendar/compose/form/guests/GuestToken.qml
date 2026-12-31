pragma ComponentBehavior: Bound

// One guest of the form: avatar, first name and a remove button, in a 26 px chip.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "../../../core/dates.js" as Dates
import "../../glyphs.js" as G

Rectangle {
    id: token

    required property var person

    signal removed(string email)

    width: tokenRow.implicitWidth + 4
    height: 26
    radius: 13
    color: Theme.fillHover

    Row {
        id: tokenRow

        x: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Avatar {
            anchors.verticalCenter: parent.verticalCenter
            name: token.person.name
            size: 18
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: token.person.name.includes("@") ? token.person.name : Dates.first(token.person.name)
            font.family: Theme.font
            font.pointSize: Theme.pt(12.5)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 22
            dim: true
            glyph: G.close
            glyphSize: 12
            label: qsTrId("calendar.guestToken.remove").arg(token.person.name)
            onClicked: token.removed(token.person.email)
        }
    }
}
