// The Camera page's frame: its shape, how round its corners are, its size and its border.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.camera
import qs.settings

// Four keyboard stops: shape, corners, size, border.
Group {
    id: group

    property int focusAt: -1
    readonly property var settings: FloatingCamera.settings
    readonly property bool round: settings.shape === "circle"

    function adjust(i, dir) {
        [shape.move, corners.step, size.step, border.move][i](dir);
        return true;
    }

    Caption {
        text: qsTr("Frame")
    }

    InfoRow {
        title: qsTr("Shape")
        wraps: true

        Segmented {
            id: shape

            label: qsTr("Shape")
            options: [["circle", qsTr("Circle")], ["square", qsTr("Square")], ["standard", "4:3"], ["wide", "16:9"], ["tall", qsTr("Tall")]]
            current: group.settings.shape
            activeFocusOnTab: false
            focused: group.focusAt === 0
            onPicked: value => FloatingCamera.set("shape", value)
        }
    }

    LevelRow {
        id: corners

        key: "corners"
        title: qsTr("Corners")
        available: !group.round
        focused: group.focusAt === 1
        format: value => group.round ? qsTr("Round") : Math.round(value * 100) + "%"
    }

    LevelRow {
        id: size

        key: "size"
        title: qsTr("Size")
        whole: true
        focused: group.focusAt === 2
        // i18n: not text
        format: value => value + " px"
    }

    InfoRow {
        title: qsTr("Border")
        wraps: true

        Segmented {
            id: border

            label: qsTr("Border")
            options: [["none", qsTr("None")], ["light", qsTr("Light")], ["accent", qsTr("Accent")]]
            current: group.settings.border
            activeFocusOnTab: false
            focused: group.focusAt === 3
            onPicked: value => FloatingCamera.set("border", value)
        }
    }
}
