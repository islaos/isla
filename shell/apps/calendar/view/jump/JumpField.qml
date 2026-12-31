// The jump popover's date field: what you type is the "Go to" text, Enter goes.
import QtQuick
import qs.apps.calendar.view.kit
import qs.services.state
import qs.ui
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Rectangle {
    id: field

    required property var host
    readonly property alias input: input

    width: parent.width
    height: 36
    radius: 18
    color: Theme.fill
    border.width: input.activeFocus ? 1.5 : 0
    border.color: Theme.accent

    Glyph {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: G.calArrowRight
        size: 17
        color: Theme.inkDim
    }
    TextInput {
        id: input

        x: 41
        width: parent.width - x - 14
        anchors.verticalCenter: parent.verticalCenter
        text: field.host.view.jumpQuery
        font.family: Theme.font
        font.pointSize: Theme.pt(13.5)
        color: Theme.ink
        selectionColor: Theme.accentTint
        clip: true
        onTextEdited: field.host.view.jumpQuery = text
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (field.host.target)
                    field.host.go(field.host.target.date);
                event.accepted = true;
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("calendar.jumpField.goTo")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
