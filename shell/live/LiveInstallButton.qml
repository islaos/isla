// The live desktop's Install islaOS button on one monitor: a small accent pill at the bottom right that stays above the windows for the whole live session.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.control.parts
import qs.services.state

// A layer surface of its own (namespace isla-live-install) in the top
// layer, sized to the button, so nothing else is mapped around it. Hidden
// while the welcome is up (it asks the same thing) and while the installer
// is open, whose full-screen window keeps its Next button at the bottom right.
PanelWindow {
    id: win

    required property ShellScreen modelData

    screen: modelData
    anchors {
        bottom: true
        right: true
    }
    // The button and 20 px of room around it; only the button takes input.
    implicitWidth: Math.ceil(Theme.ui * (button.implicitWidth + 40))
    implicitHeight: Math.ceil(Theme.ui * (button.implicitHeight + 40))
    mask: Region {
        item: button
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Live.enabled && !Live.welcoming && !Live.installing

    WlrLayershell.namespace: "isla-live-install"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        PillButton {
            id: button

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 20
            anchors.bottomMargin: 20

            text: qsTrId("live.liveInstallButton.installIslaos")
            glyph: Theme.glyph.harddisk
            primary: true
            onClicked: Live.install()
        }
    }
}
