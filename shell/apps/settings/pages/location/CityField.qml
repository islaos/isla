pragma ComponentBehavior: Bound

// Location's city field: the search glyph, the city typed and its placeholder; Enter looks it up, Esc and Tab hand the keys back to the page.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// HANDOFF "Field" as the concept draws it (`.field`): 40 high, radius 20,
// `fill` (the group under it is `raised`, which `input` matches in dark),
// padding 0 4 0 16, gap 8,
// the leading glyph 16 `inkDim`, 14 px text, `inkFaint` placeholder; a
// 2 px `accent` ring with the focus, `danger` on an error.
Rectangle {
    id: field

    property alias text: input.text
    property bool failed: false
    property bool focused: false

    signal submitted(string text)
    signal leave

    function edit() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    width: parent ? parent.width : 0
    height: 40
    radius: 20
    color: Theme.fill

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: field.failed ? Theme.danger : Theme.accent
        visible: input.activeFocus || field.failed
    }

    Ring {
        shown: field.focused && !input.activeFocus
        cornerRadius: 20
    }

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.search
    }

    TextInput {
        id: input

        x: 40
        width: field.width - x - 16
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: 80
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }

        Accessible.name: qsTrId("settings.cityField.city")

        Keys.onReturnPressed: field.submitted(text)
        Keys.onEnterPressed: field.submitted(text)
        Keys.onEscapePressed: field.leave()
        Keys.onTabPressed: field.leave()
        Keys.onBacktabPressed: field.leave()
        Keys.onUpPressed: field.leave()
        Keys.onDownPressed: field.leave()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("settings.cityField.cityThenEnter")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        acceptedButtons: Qt.LeftButton
        onPressed: mouse => {
            field.edit();
            mouse.accepted = false;
        }
    }
}
