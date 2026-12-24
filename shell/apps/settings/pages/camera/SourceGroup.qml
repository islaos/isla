pragma ComponentBehavior: Bound

// The Camera page's source: the cameras plugged in, the one in use checked, and the picture quality asked of it.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.camera
import qs.services.state
import qs.settings

Group {
    id: group

    property int deviceAt: -1
    property int qualityAt: -1
    readonly property int count: Cameras.list.length
    readonly property string current: Cameras.resolved(FloatingCamera.settings.device)

    function pick(i) {
        FloatingCamera.set("device", Cameras.list[i].id);
    }

    function adjust(dir) {
        quality.move(dir);
        return true;
    }

    Caption {
        text: qsTr("Camera")
    }

    Repeater {
        model: Cameras.list

        delegate: ListRow {
            required property var modelData
            required property int index

            glyph: Theme.glyph.camera
            title: modelData.name
            selected: modelData.id === group.current
            trail: selected ? Theme.glyph.check : ""
            trailColor: Theme.accent
            focused: group.deviceAt === index
            onClicked: group.pick(index)
        }
    }

    InfoRow {
        visible: group.count === 0
        glyph: Theme.glyph.cameraOff
        title: qsTr("No camera found")
        sub: qsTr("Plug one in and it shows up here")
    }

    InfoRow {
        title: qsTr("Quality")
        sub: qsTr("Auto asks for 720p")
        wraps: true

        Segmented {
            id: quality

            label: qsTr("Quality")
            options: [["auto", qsTr("Auto")], ["720", "720p"], ["1080", "1080p"]]
            current: FloatingCamera.settings.quality
            activeFocusOnTab: false
            focused: group.qualityAt === 0
            onPicked: value => FloatingCamera.set("quality", value)
        }
    }
}
