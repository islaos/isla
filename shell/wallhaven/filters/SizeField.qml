// The Size filter's field: a width by height ("2560x1440") typed in a small capsule, kept when Enter or leaving it finds a valid size.
import QtQuick
import qs.control.parts
import qs.services.state

// HANDOFF "Field" at the filters' scale: 36 high (the Segmented beside it),
// radius 18, `input`, 14 px text, a 2 px accent ring while typing and a
// danger one over a size it cannot read. `value` is the size in use; an
// edit that reads as WIDTHxHEIGHT (x, X or the times sign) is offered
// through `accepted(size)`, anything else goes back to `value`.
Rectangle {
    id: field

    property string value
    property bool focused: false

    signal accepted(string size)
    // Enter or Esc: the keys go back to the page.
    signal done

    readonly property string typed: input.text.trim().replace(/[X×*]/g, "x").replace(/\s+/g, "")
    readonly property bool valid: /^\d{2,5}x\d{2,5}$/.test(typed)

    function focusInput() {
        input.forceActiveFocus();
        input.selectAll();
    }

    function commit() {
        if (valid && typed !== value)
            accepted(typed);
        input.text = Qt.binding(() => field.value);
    }

    implicitWidth: 112
    implicitHeight: 36
    radius: 18
    color: Theme.input

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 20
        color: "transparent"
        border.width: 2
        border.color: field.valid ? Theme.accent : Theme.danger
        visible: input.activeFocus
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        text: field.value
        maximumLength: 11
        inputMethodHints: Qt.ImhNoPredictiveText
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.features: {
            "tnum": 1
        }
        color: field.valid || !activeFocus ? Theme.ink : Theme.danger
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true

        Accessible.name: qsTrId("wallhaven.sizeField.sizeWidthByHeight")

        Keys.onReturnPressed: field.done()
        Keys.onEnterPressed: field.done()
        Keys.onEscapePressed: {
            input.text = Qt.binding(() => field.value);
            field.done();
        }
        onActiveFocusChanged: if (!activeFocus)
            field.commit()
    }

    Ring {
        shown: field.focused && !input.activeFocus
        cornerRadius: 18
    }
}
