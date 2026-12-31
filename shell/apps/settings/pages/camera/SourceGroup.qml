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
        text: qsTrId("settings.sourceGroup.camera")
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
        title: qsTrId("settings.sourceGroup.noCameraFound")
        sub: qsTrId("settings.sourceGroup.plugOneInAndIt")
    }

    InfoRow {
        title: qsTrId("settings.sourceGroup.quality")
        sub: qsTrId("settings.sourceGroup.autoAsksFor720p")
        wraps: true

        Segmented {
            id: quality

            label: qsTrId("settings.sourceGroup.quality")
            options: [["auto", qsTrId("settings.sourceGroup.auto")], ["720", "720p"], ["1080", "1080p"]]
            current: FloatingCamera.settings.quality
            activeFocusOnTab: false
            focused: group.qualityAt === 0
            onPicked: value => FloatingCamera.set("quality", value)
        }
    }
}
