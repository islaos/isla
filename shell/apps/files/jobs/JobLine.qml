// One line of the job strip: icon, what is happening, progress bar and cancel button.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

// Shows `job` (an event from `Files.jobs`) with the texts and progress that
// `host` (the JobStrip) works out. A line that names a file blurs it in
// demo mode outside ~/Demo.
Item {
    id: line

    required property var host
    property var job: null
    readonly property bool active: job.state === "running" || job.state === "conflict"
    readonly property var named: line.host.named(job)

    height: 34

    Glyph {
        id: mark

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: line.job.state === "done" ? FileIcons.check : (line.job.state === "failed" ? FileIcons.close : (line.job.kind === "trash" ? FileIcons.trash : (line.job.kind === "extract" || line.job.kind === "compress" ? FileIcons.kinds.archive : (line.job.kind === "driveCopy" ? FileIcons.cloudUp : FileIcons.copy))))
        size: 15
        color: line.job.state === "failed" ? Theme.danger : (line.job.state === "done" ? Theme.accent : Theme.inkDim)
    }

    Text {
        id: label

        anchors.left: mark.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width * 0.5)
        text: line.host.verb(line.job)
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: line.job.state === "failed" ? Theme.danger : Theme.ink
        renderType: Theme.textRendering
        layer.enabled: line.named !== null && !Demo.reveals(line.named)
        layer.effect: DemoBlur {}
    }

    Rectangle {
        id: track

        anchors.left: label.right
        anchors.leftMargin: 14
        anchors.right: cancel.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 4
        radius: 2
        color: Theme.fill
        visible: line.job.state !== "failed"

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, line.host.fraction(line.job)))
            height: parent.height
            radius: 2
            color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: 200
                }
            }
        }
    }

    IconButton {
        id: cancel

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        diameter: 26
        glyph: FileIcons.close
        label: qsTrId("files.jobLine.cancel")
        visible: line.active
        onClicked: Files.request("cancel", {
            "job": line.job.job
        })
    }
}
