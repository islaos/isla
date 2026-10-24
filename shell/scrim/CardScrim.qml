// The scrim behind a card over the island (the Bluetooth pairing card, the session countdown): the monitor that shows the card dims, and a click on it reaches no window behind.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.bluetooth
import qs.services.power
import qs.services.state

// HANDOFF "Motion", Scrim: opacity over 260 ms OutCubic, the same under
// reduced motion. A layer surface of its own under the island (namespace
// isla-scrim, ordered below it by modules/hyprland.conf); it exists only
// while a card shows or fades, so it costs nothing otherwise. While a card
// is up it takes the pointer, so a click there reaches no window. A card
// that holds the keyboard holds the island's focus grab too, and a click
// here ends the grab, which answers it (the pairing declines, the
// countdown cancels); a pairing card that holds neither (a device started
// it) is declined by the click here itself. Only one of the two acts, so
// one click never declines two requests. As the card goes the input region
// empties at once, so the fade out never eats a click.
PanelWindow {
    id: scrim

    required property ShellScreen modelData
    readonly property bool pairingHere: Pairing.current !== null && Pairing.screen === modelData.name
    readonly property bool wanted: pairingHere || (Session.action !== "" && Session.screen === modelData.name)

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
            enabled: scrim.pairingHere && !Pairing.cardKeyboard
            onClicked: {
                const r = Pairing.current;
                if (r !== null && scrim.pairingHere)
                    Pairing.answer(r.request, false, "");
            }
        }
    }
}
