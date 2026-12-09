pragma ComponentBehavior: Bound

// A Settings app text field (Add game's search, a Custom limit, a Focus site): its glyph or unit, the text and its placeholder; Enter submits, Esc, Tab, Up and Down hand the keys back.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// Location's city field as the concept draws it (CityField): 40 high,
// radius 20, `fill`, the 16 px glyph, 14 px text, `inkFaint` placeholder,
// the accent ring while typing (`danger` when `failed`) and the keys' ring
// when `focused`. `unit` sits after the text ("fps"); `digits` takes
// only up to four digits. Every keystroke comes out as `typed`.
Rectangle {
    id: field

    property alias text: input.text
    property string glyph
    property string unit
    property string placeholder
    property string label
    property bool digits: false
    property bool failed: false
    property bool focused: false

    signal typed(string text)
    signal submitted(string text)
    signal leave

    function edit() {
        input.forceActiveFocus();
        input.selectAll();
    }

    function done(submit) {
        if (submit)
            field.submitted(input.text);
        field.leave();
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
        visible: field.glyph !== ""
        size: 16
        color: Theme.inkDim
        text: field.glyph
    }

    TextInput {
        id: input

        x: field.glyph !== "" ? 40 : 16
        width: field.width - x - 16 - (unitText.visible ? unitText.width + 8 : 0)
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: field.digits ? 4 : 80
        inputMethodHints: field.digits ? Qt.ImhDigitsOnly : Qt.ImhNone
        validator: field.digits ? digitsOnly : null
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

        onTextEdited: field.typed(text)
        Keys.onReturnPressed: field.done(true)
        Keys.onEnterPressed: field.done(true)
        Keys.onEscapePressed: field.done(false)
        Keys.onTabPressed: field.done(false)
        Keys.onBacktabPressed: field.done(false)
        Keys.onUpPressed: field.done(false)
        Keys.onDownPressed: field.done(false)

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

    RegularExpressionValidator {
        id: digitsOnly

        regularExpression: /[0-9]{0,4}/
    }

    Text {
        id: unitText

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: field.unit !== ""
        text: field.unit
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        acceptedButtons: Qt.LeftButton
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
