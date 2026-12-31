// The DPI as a large number that can be typed over, and its unit.
import QtQuick
import qs.control.parts
import qs.services.state
import "dpi.js" as Dpi

// Enter or leaving applies what was typed. `travel` is the scale's value
// on its way, which the number follows.
Item {
    id: number

    required property var device
    property int travel: 0
    property bool focused: false
    readonly property var control: device?.controls.dpi ?? null

    signal leave

    function edit() {
        input.forceActiveFocus();
        input.selectAll();
    }

    function apply() {
        const to = Dpi.typed(input.text, control);
        if (to !== control.value)
            device.set("dpi", to);
        input.text = String(to);
    }

    implicitHeight: 40

    Rectangle {
        x: 8
        width: input.width + 8
        height: 40
        radius: 8
        color: hover.hovered || input.activeFocus ? Theme.fill : "transparent"

        HoverHandler {
            id: hover

            cursorShape: Qt.IBeamCursor
        }

        Ring {
            shown: number.focused && !input.activeFocus
            cornerRadius: 8
        }
    }

    TextInput {
        id: input

        x: 12
        height: 40
        width: Math.max(contentWidth, size.advanceWidth) + 2
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: 6
        inputMethodHints: Qt.ImhDigitsOnly
        validator: RegularExpressionValidator {
            regularExpression: /[0-9]{0,6}/
        }
        activeFocusOnTab: false
        font.family: Theme.font
        font.pixelSize: Theme.fs(32)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        renderType: Theme.textRendering

        Accessible.name: qsTrId("settings.mousePage.dpi")

        onActiveFocusChanged: if (!activeFocus)
            number.apply()
        Keys.onReturnPressed: number.leave()
        Keys.onEnterPressed: number.leave()
        Keys.onTabPressed: number.leave()
        Keys.onBacktabPressed: number.leave()
        Keys.onEscapePressed: {
            text = String(number.control.value);
            number.leave();
        }

        Binding on text {
            when: !input.activeFocus
            value: String(number.travel)
            restoreMode: Binding.RestoreNone
        }
    }

    TextMetrics {
        id: size

        font: input.font
        text: "0000" // i18n: not text
    }

    Text {
        x: input.x + input.width + 10
        anchors.baseline: input.baseline
        text: qsTrId("settings.mousePage.dpi")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
