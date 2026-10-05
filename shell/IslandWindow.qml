import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services
import qs.views

// One island per monitor. The layer surface is a fixed transparent canvas
// big enough for the largest state, so the compositor never resizes it while
// the pill morphs; the input mask follows the pill, so everything around it
// stays clickable.
PanelWindow {
    id: win

    required property ShellScreen modelData

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool primary: modelData.name === IslandState.primaryScreen
    readonly property bool launcherHere: IslandState.launcherOpen && IslandState.launcherScreen === modelData.name
    property bool hoverOpen: false
    readonly property string mode: launcherHere ? "launcher" : (hoverOpen || expandedView.holding) ? "expanded" : "compact"

    readonly property int compactHeight: 32

    readonly property real targetWidth: mode === "launcher" ? launcherView.implicitWidth
        : mode === "expanded" ? expandedView.implicitWidth
        : compactView.contentWidth
    readonly property real targetHeight: mode === "launcher" ? launcherView.implicitHeight
        : mode === "expanded" ? expandedView.implicitHeight
        : compactHeight
    readonly property real targetRadius: mode === "launcher" ? 28 : mode === "expanded" ? expandedView.outerRadius : compactHeight / 2
    // Growing overshoots a little, like the island swelling open; tucking
    // back in is firmer so the resting pill never wobbles.
    readonly property bool growing: mode !== "compact"

    screen: modelData
    anchors.top: true
    implicitWidth: 760
    implicitHeight: 520
    color: "transparent"
    exclusiveZone: compactHeight
    mask: Region {
        item: shape
    }

    WlrLayershell.namespace: "island"
    WlrLayershell.layer: WlrLayer.Top
    // While the launcher is open the keyboard belongs to it: the focus grab
    // below hands this surface the keyboard and keeps it there. Exclusive
    // layer focus is not used on purpose: Hyprland then routes every click
    // on the monitor to the exclusive layer, so a click outside could never
    // be told apart and the launcher could not close on it.
    WlrLayershell.keyboardFocus: launcherHere ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onLauncherHereChanged: hoverOpen = false

    // A click anywhere outside the island ends the grab, which closes the
    // launcher; Esc and launching close it from the inside.
    HyprlandFocusGrab {
        windows: [win]
        active: win.launcherHere
        onCleared: IslandState.closeLauncher()
    }

    Spring {
        id: widthSpring

        target: win.targetWidth
        response: win.growing ? 0.44 : 0.38
        dampingFraction: win.growing ? 0.74 : 0.86
    }
    Spring {
        id: heightSpring

        target: win.targetHeight
        response: win.growing ? 0.5 : 0.4
        dampingFraction: win.growing ? 0.72 : 0.88
    }
    Spring {
        id: radiusSpring

        target: win.targetRadius
        response: 0.42
        dampingFraction: 0.9
    }

    RectangularShadow {
        x: shape.x + shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        radius: shape.clampedRadius
        blur: 28
        offset.y: 8
        color: "#000000"
        opacity: 0.55 * Math.max(0, Math.min(1, (heightSpring.value - win.compactHeight) / 40))
    }

    IslandShape {
        id: shape

        x: Math.round((win.width - width) / 2)
        bodyWidth: widthSpring.value
        bodyHeight: heightSpring.value
        radius: radiusSpring.value

        // On the shape itself, so it stays hovered over every child,
        // buttons included.
        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    collapse.stop();
                    expand.start();
                } else {
                    expand.stop();
                    collapse.start();
                }
            }
        }

        // Background click: expands the resting island at once.
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.mode === "compact") win.hoverOpen = true
        }

        Item {
            id: body

            x: shape.shoulder
            width: shape.bodyWidth
            height: shape.bodyHeight
            clip: true

            Reveal {
                anchors.fill: parent
                shown: win.mode === "compact"
                delay: 120
                outDuration: 110
                fromScale: 0.9

                CompactView {
                    id: compactView

                    anchors.fill: parent
                    monitor: win.monitor
                    primary: win.primary
                }
            }

            ExpandedView {
                id: expandedView

                x: Math.round((parent.width - width) / 2)
                width: implicitWidth
                height: implicitHeight
                shown: win.mode === "expanded"
            }

            LauncherView {
                id: launcherView

                x: Math.round((parent.width - width) / 2)
                width: implicitWidth
                height: implicitHeight
                shown: win.launcherHere
            }
        }
    }

    Timer {
        id: expand

        interval: 110
        onTriggered: win.hoverOpen = true
    }
    Timer {
        id: collapse

        interval: 320
        onTriggered: win.hoverOpen = false
    }
}
