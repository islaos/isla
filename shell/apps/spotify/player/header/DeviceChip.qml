// The device chip under the player titles (the door to the device drawer), and the passing notice that takes its slot.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.view.hints
import qs.services.state
import qs.ui
import qs.ui.motion

// 24 tall. Here: fill, the device's glyph and name. Elsewhere: accent tint,
// cast glyph, "Playing on X" (the one state to notice). None: faint, "No
// device". The caret flips while the drawer is open. A notice (Spotify.say)
// replaces the chip for its duration: the chip leaves upward, the notice
// rises in, 240 ms OutCubic.
Item {
    id: slot

    property bool open: false
    property bool showKeys: false
    // Keeps the chip over a notice another part already shows.
    property bool quietNotice: false
    readonly property var device: Spotify.device
    readonly property bool here: device !== null && Spotify.deviceIsHere
    readonly property bool remote: device !== null && !Spotify.deviceIsHere
    readonly property bool noticing: Spotify.notice !== "" && !quietNotice
    readonly property alias chip: chip

    signal clicked

    implicitWidth: chip.width
    implicitHeight: 24

    function deviceGlyph(type) {
        if (type === "Smartphone" || type === "Tablet") // i18n: not text
            return Icons.phone;
        if (type === "Computer") // i18n: not text
            return Icons.computer;
        return type === "TV" ? Icons.television : Icons.speaker; // i18n: not text
    }

    // Remote: the ink fill clears and the accent tint fades in over it.
    function chipColor() {
        if (remote)
            return Qt.alpha(Theme.fill, 0);
        return mouse.containsMouse || open ? Theme.fillHover : Theme.fill;
    }

    function inkColor() {
        if (remote)
            return Theme.accent;
        if (device === null)
            return Theme.inkFaint;
        return mouse.containsMouse || open ? Theme.ink : Theme.inkDim;
    }

    Rectangle {
        id: chip

        width: chipRow.implicitWidth + 15
        height: 24
        radius: 12
        color: slot.chipColor()
        opacity: slot.noticing ? 0 : 1
        enabled: !slot.noticing
        transform: Translate {
            y: slot.noticing ? -6 : 0

            Behavior on y {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }
        }
        activeFocusOnTab: false
        Accessible.role: Accessible.Button
        Accessible.name: qsTrId("spotify.deviceChip.chooseADevice")
        Accessible.description: slot.device ? slot.device.name : qsTrId("spotify.deviceChip.noDevice")
        Accessible.onPressAction: slot.clicked()
        Keys.onReturnPressed: slot.clicked()
        Keys.onSpacePressed: slot.clicked()

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        HoverFill {
            anchors.fill: parent
            radius: chip.radius
            color: Theme.accentTint
            on: slot.remote
        }

        DeviceLabel {
            id: chipRow

            owner: slot
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: slot.clicked()
        }

        FocusRing {
            shown: chip.activeFocus
            radius: 12
        }

        KeyTip {
            side: "right"
            text: "Ctrl D" // i18n: not text
            shown: slot.showKeys
        }
    }

    // The notice in the chip's slot: info dim, ok with an accent glyph, error in danger.
    DeviceNotice {
        shown: slot.noticing
    }
}
