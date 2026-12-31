// The Bluetooth adapter's name field in the Settings app: what other devices see, typed and saved with Enter; Esc puts the name back.
import QtQuick
import qs.control.parts
import qs.services.state

// HANDOFF "Field" as the concept draws it: 40 high, radius 20, `fill` (on
// the `raised` group, which `input` matches in dark), padding 0 4 0 16, 14 px
// text; a 2 px `accent` ring with the focus. It shows `name` until typed
// into; Enter emits `saved` with the trimmed text, Esc and Tab hand the
// keys back.
Rectangle {
    id: field

    property string name
    property bool focused: false

    signal saved(string text)
    signal leave

    function edit() {
        input.text = name;
        input.forceActiveFocus();
        input.selectAll();
    }

    function save() {
        saved(input.text.trim());
        leave();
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
        border.color: Theme.accent
        visible: input.activeFocus
    }

    Ring {
        shown: field.focused && !input.activeFocus
        cornerRadius: 20
    }

    TextInput {
        id: input

        x: 16
        width: field.width - 32
        height: 30
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        text: field.name
        maximumLength: 64
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true

        Accessible.name: qsTrId("control.nameField.bluetoothName")

        onActiveFocusChanged: if (!activeFocus)
            text = Qt.binding(() => field.name)
        Keys.onReturnPressed: field.save()
        Keys.onEnterPressed: field.save()
        Keys.onEscapePressed: field.leave()
        Keys.onTabPressed: field.leave()
        Keys.onBacktabPressed: field.leave()
    }
}
