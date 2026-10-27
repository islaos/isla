pragma ComponentBehavior: Bound

// The hub's apps (IslaState.apps in the hub) on a raised pill: round icon buttons with a count badge and a running dot, wrapping to a new row when full.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui

// Round, icon-only buttons drawing the Isla theme's white glyphs, tinted
// ink: a count badge on any app with something waiting, a dot under one
// running in the background. As many per row as the width holds (9 at
// the panel's 396), the next ones on a new row; the list drives it, so a
// new IslaApp shows up here and in the launcher. A tooltip names the
// hovered app and its keybind, so the shortcut is learned on the way. A
// right click on a web app running in the background asks the panel for
// its menu (Reload, Quit).
Item {
    id: dock

    // Output the buttons open their view on.
    property string screenName
    // The app the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1

    // A right click on an app's button: `app` (IslaApp) and the button,
    // for the panel's menu to open under.
    signal menuRequested(QtObject app, Item button)

    // The apps with a button here (IslaApp.inHub).
    readonly property var shown: IslaState.apps.filter(a => a.inHub)
    readonly property int count: shown.length
    readonly property int inset: 4
    readonly property int diameter: 32
    readonly property int spacing: 8
    readonly property int cols: Math.max(1, Math.floor((width - 2 * inset + spacing) / (diameter + spacing)))
    readonly property int rows: Math.max(1, Math.ceil(count / cols))

    implicitHeight: rows * diameter + (rows - 1) * spacing + 2 * inset

    function activate(i) {
        const app = shown[i];
        if (app)
            app.openRequested(screenName);
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(height / 2, 20)
        color: Theme.raised
    }

    Grid {
        x: dock.inset
        y: dock.inset
        columns: dock.cols
        spacing: dock.spacing

        Repeater {
            model: dock.shown

            delegate: Item {
                id: button

                required property var modelData
                required property int index
                readonly property bool hovered: mouse.containsMouse
                readonly property string tipTitle: modelData.name
                readonly property string tipHint: modelData.shortcut
                // The app's white glyph in the Isla theme ("isla-mono-<icon>",
                // whatever style the theme draws apps in).
                readonly property string glyphSource: modelData.icon !== "" ? Quickshell.iconPath("isla-mono-" + modelData.icon, true) : ""

                width: dock.diameter
                height: dock.diameter

                onHoveredChanged: tips.track(button, hovered)

                Accessible.role: Accessible.Button
                Accessible.name: "Open " + modelData.name + (modelData.unread > 0 ? ", " + modelData.unread + " unread" : "") + (modelData.shortcut ? " (" + modelData.shortcut + ")" : "")

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    // Rest: the hover fill at alpha 0, so its fade keeps the
                    // colour (ui/motion/HoverFill).
                    color: button.hovered ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)
                    scale: mouse.pressed ? 0.92 : 1

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: 160
                            easing.type: Easing.OutBack
                        }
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
                    shown: dock.focusIndex === button.index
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
                    x: button.width + 6 - width
                    y: -4
                    width: Math.max(height, badgeText.implicitWidth + 12)
                    height: 21
                    radius: height / 2
                    color: Theme.accent
                    border.width: 2
                    border.color: Theme.raised

                    Text {
                        id: badgeText

                        anchors.centerIn: parent
                        text: parent.count > 99 ? "99+" : String(parent.count)
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        font.weight: Font.Bold
                        font.features: { "tnum": 1 }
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
                            button.modelData.openRequested(dock.screenName);
                            return;
                        }
                        tips.hide();
                        dock.menuRequested(button.modelData, button);
                    }
                }
            }
        }
    }

    HoverTip {
        id: tips
    }
}
