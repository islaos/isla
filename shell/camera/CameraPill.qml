// The floating camera's button pill: next shape, mirror, settings and close, risen into place while it is wanted.
import QtQuick
import qs.services.camera
import qs.services.state

Rectangle {
    id: pill

    property bool wanted: false
    // How many of the four buttons the frame has room for, 2 to 4.
    property int room: 4
    // A button has the keyboard.
    readonly property bool focused: shape.activeFocus || mirror.activeFocus || settings.activeFocus || close.activeFocus

    width: row.width + 8
    height: 36
    radius: 18
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line
    opacity: wanted ? 1 : 0

    transform: Translate {
        y: pill.wanted || Theme.reducedMotion ? 0 : 6

        Behavior on y {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 80 : pill.wanted ? 160 : 120
            easing.type: Easing.OutCubic
        }
    }

    // A dark hairline outside the light one, for a picture as pale as it.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        z: -1
        radius: height / 2
        color: Theme.shadow
    }

    Row {
        id: row

        x: 4
        y: 4
        spacing: 2

        PillKey {
            id: shape

            visible: pill.room >= 3
            glyph: Theme.glyph.shapes
            label: qsTrId("camera.cameraPill.nextShape")
            onClicked: FloatingCamera.nextShape()
        }
        PillKey {
            id: mirror

            visible: pill.room >= 4
            glyph: Theme.glyph.flipHorizontal
            label: qsTrId("camera.cameraPill.mirrorPicture")
            checkable: true
            toggled: FloatingCamera.settings.mirror
            onClicked: FloatingCamera.set("mirror", !FloatingCamera.settings.mirror)
        }
        PillKey {
            id: settings

            glyph: Theme.glyph.settings
            label: qsTrId("camera.cameraPill.cameraSettings")
            onClicked: SettingsApp.open("", "camera")
        }
        PillKey {
            id: close

            glyph: Theme.glyph.close
            label: qsTrId("camera.cameraPill.closeCamera")
            onClicked: FloatingCamera.hide()
        }
    }
}
