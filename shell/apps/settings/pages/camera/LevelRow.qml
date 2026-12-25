// A Camera page slider with its name: one numeric setting over its whole range, and its value at the end.
import QtQuick
import qs.control.parts
import qs.services.camera
import qs.services.state
import "../../../../services/camera/camera.js" as Rules

// `key` is the setting; `format` turns its value into the words at the
// right. Off `available` the row fades and takes no input.
Item {
    id: row

    required property string key
    property string title
    property var format: value => String(value)
    property bool available: true
    property bool focused: false
    // Sizes are whole pixels.
    property bool whole: false

    readonly property var range: Rules.limit(key)
    readonly property real value: FloatingCamera.settings[key]

    function step(dir) {
        if (available)
            slider.step(dir);
    }

    width: parent ? parent.width : 0
    implicitHeight: 44
    opacity: available ? 1 : 0.34

    Text {
        x: 12
        width: 120
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: row.title
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Slider {
        id: slider

        x: 136
        width: row.width - x - 80
        anchors.verticalCenter: parent.verticalCenter
        enabled: row.available
        label: row.title
        value: (row.value - row.range[0]) / (row.range[1] - row.range[0])
        focused: row.focused
        onMoved: v => {
            const next = row.range[0] + v * (row.range[1] - row.range[0]);
            FloatingCamera.set(row.key, row.whole ? Math.round(next) : Math.round(next * 100) / 100);
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: row.format(row.value)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
