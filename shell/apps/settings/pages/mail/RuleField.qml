pragma ComponentBehavior: Bound

// A Mail rule's text field (From, Gmail search): its glyph, the text and its placeholder; Enter or leaving keeps what was typed, Esc puts the saved text back.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// Location's city field as the concept draws it (CityField): 40 high,
// radius 20, `fill`, the 16 px glyph, 14 px text, `inkFaint` placeholder,
// the accent ring while typing and the keys' ring when `focused`. `value`
// is the saved text: the field shows it until edited, and `committed`
// asks the page to save a change. Tab, Up and Down hand the keys back
// (`leave`) after keeping the text; Esc drops the edit.
Rectangle {
    id: field

    property string value
    property string glyph
    property string placeholder
    property string label
    property bool focused: false

    signal committed(string text)
    signal leave

    function edit() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function keep() {
        const text = input.text.trim();
        if (text !== field.value)
            field.committed(text);
    }

    function done(save) {
        if (save)
            keep();
        else
            input.text = field.value;
        field.leave();
    }

    width: parent ? parent.width : 0
    height: 40
    radius: 20
    color: Theme.fill

    onValueChanged: if (!input.activeFocus)
        input.text = value

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: input.activeFocus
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
        text: field.glyph
    }

    TextInput {
        id: input

        x: 40
        width: field.width - x - 16
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: 200
        text: field.value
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

        Accessible.name: field.label

        onActiveFocusChanged: if (!activeFocus)
            field.keep()
        Keys.onReturnPressed: field.done(true)
        Keys.onEnterPressed: field.done(true)
        Keys.onEscapePressed: field.done(false)
        Keys.onTabPressed: field.done(true)
        Keys.onBacktabPressed: field.done(true)
        Keys.onUpPressed: field.done(true)
        Keys.onDownPressed: field.done(true)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            elide: Text.ElideRight
            visible: input.text === ""
            text: field.placeholder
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
