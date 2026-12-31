// Over the picker strip: a spinner while loading, else why it is empty or what failed.
import QtQuick
import qs.apps.files.picker
import qs.services.state
import "tray-logic.js" as Logic

Item {
    id: status

    required property TrayController controller
    required property real factor

    PickSpinner {
        anchors.centerIn: parent
        visible: status.controller.loading
        size: Math.round(22 * status.factor)
    }

    Text {
        anchors.centerIn: parent
        visible: !status.controller.loading && status.controller.entries.length === 0
        text: status.controller.error !== "" ? status.controller.error : (status.controller.filtering && status.controller.raw.length > 0 ? Logic.noneLabel(status.controller.types) : qsTrId("files.trayStatus.nothingHere"))
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(13 * status.factor))
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
