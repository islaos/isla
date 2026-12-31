// One round app button of the apps widget: the app's glyph, a count badge and a running dot.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.panel.hub
import qs.services.state
import qs.ui

// Drawn in the Isla theme's white glyphs tinted ink; the apps widget lays them out
// and owns the tooltip and the menu.
Item {
    id: button

    property int diameter: 32
    property bool focused: false
    // The right click: the panel opens the app's menu under this button.
    signal menuRequested(QtObject app, Item button)
    // A left click.
    signal opened

    required property var modelData
    required property int index
    readonly property bool hovered: mouse.containsMouse
    readonly property string tipTitle: modelData.name
    readonly property string tipHint: modelData.shortcut
    // The app's white glyph in the Isla theme ("isla-mono-<icon>",
    // whatever style the theme draws apps in).
    readonly property string glyphSource: modelData.icon !== "" ? Quickshell.iconPath("isla-mono-" + modelData.icon, true) : ""

    width: button.diameter
    height: button.diameter

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("panel.appButton.open").arg(modelData.name) + (modelData.unread > 0 ? ", " + qsTrId("panel.appButton.nUnread", modelData.unread) : "") + (modelData.shortcut ? " (" + modelData.shortcut + ")" : "")

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        // Rest: the hover fill at alpha 0, so its fade keeps the
        // colour (ui/motion/HoverFill).
        color: button.hovered ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)
        scale: pressSpring.value

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
        // The press: the mock's spring (0.2 / 0.62), so release overshoots a hair.
        Spring {
            id: pressSpring

            target: mouse.pressed && !Theme.reducedMotion ? 0.92 : 1
            response: 0.2
            dampingFraction: 0.62
            epsilon: 0.0005
        }

        // The theme's small master, rendered from the SVG at
        // the button's own pixel size.
        IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            // Rasterized at the interface size, sharp under the island's scale.
            backer.sourceSize.width: actualSize * Theme.ui
            backer.sourceSize.height: actualSize * Theme.ui
            visible: button.glyphSource !== ""
            source: button.glyphSource
            asynchronous: true
            // The white master in the ink of the theme, its
            // layer at the interface size so it stays sharp.
            layer.enabled: visible
            layer.textureSize: Qt.size(Math.ceil(width * Theme.ui), Math.ceil(height * Theme.ui))
            layer.effect: MultiEffect {
                colorization: 1
                colorizationColor: Theme.ink
            }
        }
        Glyph {
            anchors.centerIn: parent
            visible: button.glyphSource === ""
            size: 18
            text: button.modelData.glyph
        }
    }

    HubRing {
        shown: button.focused
        cornerRadius: button.width / 2
    }

    // Running in the background: a small dot at the foot.
    Rectangle {
        x: Math.round((button.width - width) / 2)
        y: button.height - 5
        width: 4
        height: 4
        radius: 2
        color: Theme.inkDim
        opacity: button.modelData.running ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    // Something waiting in the app. The ring, in the dock's own
    // raised color, cuts the badge out of the glyph it overlaps.
    Rectangle {
        readonly property int count: button.modelData.unread

        visible: count > 0
        x: button.width + 8 - width
        y: -6
        width: Math.max(height, badgeText.implicitWidth + 8)
        height: 16
        radius: height / 2
        color: Theme.accent
        border.width: 2
        border.color: Theme.raised

        Text {
            id: badgeText

            anchors.centerIn: parent
            text: parent.count > 99 ? "99+" : String(parent.count)
            font.family: Theme.font
            font.pixelSize: Theme.fs(10)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button !== Qt.RightButton) {
                button.opened();
                return;
            }
            button.menuRequested(button.modelData, button);
        }
    }
}
