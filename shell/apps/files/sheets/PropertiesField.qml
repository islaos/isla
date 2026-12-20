// One label and selectable value line of the properties sheet.
import QtQuick
import qs.apps.files.widgets
import qs.services.state
import qs.services.demo

// `veiled` blurs the value in demo mode.
Row {
    id: field

    property string label: ""
    property string value: ""
    property bool veiled: false

    spacing: 12

    Text {
        width: 100
        text: field.label
        horizontalAlignment: Text.AlignRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    TextEdit {
        width: parent.width - 112
        text: field.value
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.WrapAnywhere
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        layer.enabled: field.veiled
        layer.effect: DemoBlur {}
    }
}
