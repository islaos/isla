pragma ComponentBehavior: Bound

// The Wallpaper page's local search: a small field at the label row's right that filters the grid shown by name, title and tag as you type, with a button that clears it.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui

// review/animated-wallpaper/ui-2: 220 wide and 32 high, radius 16,
// `input`, the 14 px search glyph dim, 12 px words, a faint placeholder,
// the 2 px accent ring while typing. `query` follows the words 100 ms
// after the last key (a word typed is one filter, not one per letter);
// clearing is at once. Esc clears the words, a second Esc leaves the
// field, Tab hands the keys on (`leave(dir)`).
Rectangle {
    id: field

    property bool focused: false
    property string query: ""

    signal leave(int dir)

    function focusInput() {
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function clear() {
        input.text = "";
        settle.stop();
        query = "";
    }

    Timer {
        id: settle

        interval: 100
        onTriggered: field.query = input.text.trim()
    }

    width: 220
    height: 32
    radius: 16
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 18
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: input.activeFocus
    }

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        size: 14
        color: Theme.inkDim
        text: Theme.glyph.search
    }

    TextInput {
        id: input

        x: 32
        width: (clearButton.visible ? clearButton.x : parent.width - 8) - 4 - x
        height: 24
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: 80
        onTextChanged: settle.restart()
        inputMethodHints: Qt.ImhNoPredictiveText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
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

        Accessible.role: Accessible.EditableText
        Accessible.name: qsTrId("wallpaper.findField.searchByTitleOrTag")

        Keys.onEscapePressed: input.text === "" ? field.leave(0) : field.clear()
        Keys.onTabPressed: field.leave(1)
        Keys.onBacktabPressed: field.leave(-1)
        Keys.onDownPressed: field.leave(1)
        Keys.onUpPressed: field.leave(-1)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("wallpaper.findField.searchByTitleOrTag")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    RoundButton {
        id: clearButton

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        glyph: Theme.glyph.close
        label: qsTrId("wallpaper.findField.clearTheSearch")
        onClicked: field.clear()
    }

    Ring {
        shown: field.focused && !input.activeFocus
        cornerRadius: 16
    }
}
