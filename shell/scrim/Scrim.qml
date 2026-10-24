// The scrim behind a card or overlay outside the island (the pairing card, the window switcher, the workspace overview): its monitor dims, and a click on it reaches no window behind.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.island
import qs.services.state

// HANDOFF "Motion", Scrim: opacity over 260 ms OutCubic, the same under
// reduced motion. A layer surface of its own under the island (namespace
// isla-scrim, ordered below it by modules/hyprland.conf), one per monitor;
// it is mapped only while a ScrimHold (Scrims) is on for its monitor or
// the shade still fades, so it costs nothing otherwise. While held it
// takes the pointer, and a click goes to the newest hold when that hold
// catches clicks. As the last hold goes the input region empties at once,
// so the fade out never eats a click.
PanelWindow {
    id: scrim

    required property ShellScreen modelData
    // Null while a removed monitor's scrim is torn down.
    readonly property ScrimHold hold: modelData ? Scrims.on(modelData.name) : null
    readonly property bool wanted: hold !== null

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: wanted || shade.opacity > 0.001
    mask: Region {
        item: scrim.wanted ? shade : null
    }

    WlrLayershell.namespace: "isla-scrim"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        id: shade

        anchors.fill: parent
        color: Theme.scrim
        opacity: scrim.wanted ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: scrim.wanted && scrim.hold.catches && !Scrims.grabbed
            onClicked: {
                const h = scrim.hold;
                if (h !== null && h.catches)
                    h.clicked();
            }
        }
    }
}
