// What the floating camera says while it has no picture: none found, in use elsewhere, or starting.
import QtQuick
import qs.services.camera
import qs.services.state
import qs.ui

// A glyph and a short title fit the smallest circle; from 200 px the title
// is the full one and a line says what to do. It moves up out of the way
// of the button pill (`clearance`, the height taken at the bottom).
Item {
    id: notice

    property real clearance: 0

    readonly property string problem: FloatingCamera.problem
    readonly property bool roomy: Math.min(width, height) >= 200
    readonly property real lift: Math.min(0, (height - block.height) / 2 - clearance - 6)

    visible: !FloatingCamera.live

    function title() {
        if (problem === "missing")
            return roomy ? qsTrId("camera.cameraNotice.noCameraFound") : qsTrId("camera.cameraNotice.noCamera");
        if (problem === "busy")
            return roomy ? qsTrId("camera.cameraNotice.cameraUnavailable") : qsTrId("camera.cameraNotice.cameraBusy");
        return roomy ? qsTrId("camera.cameraNotice.startingCamera") : qsTrId("camera.cameraNotice.starting");
    }

    function advice() {
        if (problem === "missing")
            return qsTrId("camera.cameraNotice.plugOneInAndIt");
        if (problem === "busy")
            return qsTrId("camera.cameraNotice.closeTheAppUsingIt");
        return "";
    }

    Column {
        id: block

        anchors.horizontalCenter: parent.horizontalCenter
        y: (notice.height - height) / 2
        width: Math.round(notice.width * 0.72)
        spacing: 4

        transform: Translate {
            y: notice.lift

            Behavior on y {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }
        }

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            size: notice.roomy ? 32 : 22
            color: Theme.inkDim
            text: notice.problem === "" ? Theme.glyph.camera : Theme.glyph.cameraOff
        }
        NoticeLine {
            text: notice.title()
            font.pixelSize: Theme.fs(notice.roomy ? 14 : 12)
            font.weight: Font.Bold
            color: Theme.ink
        }
        NoticeLine {
            visible: notice.roomy && text !== ""
            text: notice.advice()
        }
    }

    Accessible.role: Accessible.StaticText
    Accessible.name: visible ? title() + " " + advice() : ""
}
