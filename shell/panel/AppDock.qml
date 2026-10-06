pragma ComponentBehavior: Bound

// The hover panel's dock: Isla's apps with badges and running marks, plus search, minimal pill, settings and power.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui

// The island's own apps (IslaState.apps) as a dock: round, icon-only
// buttons drawing the Isla theme's white glyphs on an inset pill, a count
// badge on any app with something waiting, a dot under one running in the
// background, and at the other end search,
// the minimal pill toggle, settings and power. A tooltip names the hovered
// button and its keybind, so the shortcut is learned on the way.
Item {
    id: dock

    // Output the buttons open their view on.
    property string screenName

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
        color: Theme.fill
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
                        visible: button.glyphSource !== ""
                        source: button.glyphSource
                        asynchronous: true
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
                // color, cuts the badge out of the glyph it overlaps.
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
                    border.color: Qt.tint(Theme.pill, Theme.fill)

                    Text {
                        id: badgeText

                        anchors.centerIn: parent
                        text: parent.count > 99 ? "99+" : String(parent.count)
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        color: Theme.inkOnAccent
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: button.modelData.openRequested(dock.screenName)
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
            id: minimal

            readonly property string tipTitle: IslaState.minimal ? "Show full pill" : "Minimal pill"
            readonly property string tipHint: "Super+I"

            diameter: dock.diameter
            quiet: !IslaState.minimal
            on: IslaState.minimal
            label: tipTitle + " (Super+I)"
            // nf-md-arrow_collapse_horizontal / arrow_expand_horizontal
            glyph: IslaState.minimal ? String.fromCodePoint(0xF084E) : String.fromCodePoint(0xF084C)
            onHoveredChanged: dock.track(minimal, hovered)
            onClicked: IslaState.toggleMinimal()
        }
        CircleButton {
            id: settings

            readonly property string tipTitle: "Settings"
            readonly property string tipHint: ""

            diameter: dock.diameter
            quiet: true
            label: "Settings"
            glyph: Theme.glyph.settings
            onHoveredChanged: dock.track(settings, hovered)
            onClicked: IslaState.noctalia(["settings-toggle"])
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

    // Opaque, since it floats over whatever sits above the dock.
    Rectangle {
        id: tip

        readonly property var target: dock.tipButton

        x: target ? Math.round(Math.max(0, Math.min(dock.width - width, target.mapToItem(dock, 0, 0).x + (target.width - width) / 2))) : 0
        y: -height - 6
        width: tipRow.implicitWidth + 20
        height: 26
        radius: height / 2
        color: Qt.tint(Theme.pill, Theme.fillHover)
        opacity: dock.tipShown ? 1 : 0
        scale: dock.tipShown ? 1 : 0.94
        transformOrigin: Item.Bottom
        visible: opacity > 0

        Behavior on x {
            enabled: tip.visible

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: tipRow

            anchors.centerIn: parent
            spacing: 7

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tip.target ? tip.target.tipTitle : ""
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: tip.target ? tip.target.tipHint : ""
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }
    }
}
