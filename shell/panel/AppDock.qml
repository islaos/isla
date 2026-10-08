pragma ComponentBehavior: Bound

// The panel's dock: Isla's apps with badges and running marks, plus search, the expanded pill pin, island settings and power.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.services.island
import qs.services.state
import qs.ui

// The island's own apps (IslaState.apps) as a dock: round, icon-only
// buttons drawing the Isla theme's white glyphs, tinted ink, on a raised pill, a count
// badge on any app with something waiting, a dot under one running in the
// background, and at the other end search, the expanded pill pin
// (Super+I), the island's settings (a right click: the system's) and
// power. A tooltip names the hovered button and its keybind, so the
// shortcut is learned on the way. A right click on a web app running in
// the background asks the panel for its menu (Reload, Quit).
Item {
    id: dock

    // Output the buttons open their view on.
    property string screenName

    // A right click on an app's button: `app` (IslaApp) and the button,
    // for the panel's menu to open under.
    signal menuRequested(QtObject app, Item button)

    // The button under the pointer, and the one the tooltip names. The
    // latter outlives the hover so the tooltip fades out with its text.
    // Buttons carry `tipTitle` and `tipHint` for it.
    property var hoveredButton: null
    property var tipButton: null
    property bool tipShown: false

    readonly property int inset: 4
    readonly property int diameter: height - 2 * inset

    function track(button, hovered) {
        if (hovered)
            hoveredButton = button;
        else if (hoveredButton === button)
            hoveredButton = null;
    }

    // A sweep along the row moves a shown tooltip at once; a fresh hover
    // waits a beat, so passing over the dock does not flash one.
    onHoveredButtonChanged: {
        if (hoveredButton === null) {
            tipDelay.stop();
            tipShown = false;
        } else if (tipShown) {
            tipButton = hoveredButton;
        } else {
            tipDelay.restart();
        }
    }

    Timer {
        id: tipDelay

        interval: 300
        onTriggered: {
            dock.tipButton = dock.hoveredButton;
            dock.tipShown = true;
        }
    }

    Rectangle {
        id: track

        anchors.fill: parent
        radius: height / 2
        color: Theme.raised
    }

    Row {
        id: buttons

        x: dock.inset
        y: dock.inset
        spacing: 8

        Repeater {
            model: IslaState.apps

            delegate: Item {
                id: button

                required property var modelData
                readonly property bool hovered: mouse.containsMouse
                readonly property string tipTitle: modelData.name
                readonly property string tipHint: modelData.shortcut
                // The app's white glyph in the Isla theme ("isla-mono-<icon>",
                // whatever style the theme draws apps in).
                readonly property string glyphSource: modelData.icon !== "" ? Quickshell.iconPath("isla-mono-" + modelData.icon, true) : ""

                width: dock.diameter
                height: dock.diameter

                onHoveredChanged: dock.track(button, hovered)

                Accessible.role: Accessible.Button
                Accessible.name: "Open " + modelData.name + (modelData.unread > 0 ? ", " + modelData.unread + " unread" : "") + (modelData.shortcut ? " (" + modelData.shortcut + ")" : "")

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: button.hovered ? Theme.fillHover : "transparent"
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
                        // The menu takes the tooltip's place.
                        tipDelay.stop();
                        dock.tipShown = false;
                        dock.menuRequested(button.modelData, button);
                    }
                }
            }
        }
    }

    Row {
        id: tools

        anchors.right: parent.right
        anchors.rightMargin: dock.inset
        y: dock.inset
        spacing: 4

        CircleButton {
            id: search

            readonly property string tipTitle: "Search apps"
            readonly property string tipHint: "Super"

            diameter: dock.diameter
            quiet: true
            label: "Search apps (Super)"
            glyph: Theme.glyph.search
            onHoveredChanged: dock.track(search, hovered)
            onClicked: IslaState.openLauncher(dock.screenName)
        }
        CircleButton {
            id: pin

            readonly property string tipTitle: "Expanded pill"
            readonly property string tipHint: "Super+I"

            diameter: dock.diameter
            quiet: !IslaState.pinned
            on: IslaState.pinned
            label: tipTitle + " (Super+I)"
            // nf-md-arrow_collapse_horizontal / arrow_expand_horizontal
            glyph: IslaState.pinned ? String.fromCodePoint(0xF084E) : String.fromCodePoint(0xF084C)
            onHoveredChanged: dock.track(pin, hovered)
            onClicked: IslaState.togglePinned()
        }
        CircleButton {
            id: settings

            readonly property string tipTitle: "Island settings"
            readonly property string tipHint: "Right click: system"

            diameter: dock.diameter
            quiet: true
            label: "Island settings"
            glyph: Theme.glyph.settings
            onHoveredChanged: dock.track(settings, hovered)
            onClicked: Decks.deck(dock.screenName)?.openScreen("settings")

            // Noctalia's own settings, as the button opened before.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: IslaState.noctalia(["settings-toggle"])
            }
        }
        CircleButton {
            id: power

            readonly property string tipTitle: "Power"
            readonly property string tipHint: ""

            diameter: dock.diameter
            quiet: true
            label: "Power"
            glyph: Theme.glyph.power
            onHoveredChanged: dock.track(power, hovered)
            onClicked: IslaState.noctalia(["panel-toggle", "session"])
        }
    }

    DockTip {
        target: dock.tipButton
        shown: dock.tipShown
    }
}
