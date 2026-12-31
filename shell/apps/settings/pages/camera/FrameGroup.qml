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
        text: qsTrId("settings.frameGroup.frame")
    }

    InfoRow {
        title: qsTrId("settings.frameGroup.shape")
        wraps: true

        Segmented {
            id: shape

            label: qsTrId("settings.frameGroup.shape")
            options: [["circle", qsTrId("settings.frameGroup.circle")], ["square", qsTrId("settings.frameGroup.square")], ["standard", "4:3"], ["wide", "16:9"], ["tall", qsTrId("settings.frameGroup.tall")]]
            current: group.settings.shape
            activeFocusOnTab: false
            focused: group.focusAt === 0
            onPicked: value => FloatingCamera.set("shape", value)
        }
    }

    LevelRow {
        id: corners

        key: "corners"
        title: qsTrId("settings.frameGroup.corners")
        available: !group.round
        focused: group.focusAt === 1
        format: value => group.round ? qsTrId("settings.frameGroup.round") : Math.round(value * 100) + "%"
    }

    LevelRow {
        id: size

        key: "size"
        title: qsTrId("settings.frameGroup.size")
        whole: true
        focused: group.focusAt === 2
        // i18n: not text
        format: value => value + " px"
    }

    InfoRow {
        title: qsTrId("settings.frameGroup.border")
        wraps: true

        Segmented {
            id: border

            label: qsTrId("settings.frameGroup.border")
            options: [["none", qsTrId("settings.frameGroup.none")], ["light", qsTrId("settings.frameGroup.light")], ["accent", qsTrId("settings.frameGroup.accent")]]
            current: group.settings.border
            activeFocusOnTab: false
            focused: group.focusAt === 3
            onPicked: value => FloatingCamera.set("border", value)
        }
    }
}
