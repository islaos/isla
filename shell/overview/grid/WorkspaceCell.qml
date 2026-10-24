pragma ComponentBehavior: Bound

// One workspace in the overview: its monitor in miniature on the fill with its windows where they sit, a 2 px hover or drop ring, the 2 px accent ring while it is on its monitor, its label with the attention dot; a click goes there, a dropped window moves there.
import QtQuick
import Quickshell.Widgets
import qs.overview
import qs.panel.hub
import qs.services.state
import qs.ui.motion
import "../overview.js" as Plan

Item {
    id: cell

    // The HyprlandWorkspace.
    property var workspace: null
    // The box's size, and the ShellScreen it miniaturizes.
    property real boxWidth: 224
    property real boxHeight: 126
    property var screen: null
    property bool capturing: false
    property CaptureQueue queue: null
    property DragGhost ghost: null

    readonly property bool shown: workspace !== null && workspace.active
    readonly property bool keyFocus: Overview.keyed && Overview.selected === workspace
    readonly property bool attention: workspace !== null && workspace.urgent
    // A window from another workspace is held over this one.
    readonly property bool dropHot: drop.containsDrag && ghost !== null && ghost.toplevel !== null && ghost.toplevel.workspace !== workspace

    width: boxWidth
    height: boxHeight + Plan.labelHeight

    MotionArea {
        id: area

        width: cell.boxWidth
        height: cell.boxHeight
        cursorShape: Qt.PointingHandCursor
        onClicked: Overview.go(cell.workspace)

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.fill
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"

            // The live model, so a refresh or a move rebuilds no tile
            // (each would capture again).
            Repeater {
                model: cell.workspace ? cell.workspace.toplevels : null

                delegate: WindowTile {
                    required property var modelData

                    toplevel: modelData
                    screen: cell.screen
                    boxWidth: cell.boxWidth
                    boxHeight: cell.boxHeight
                    capturing: cell.capturing
                    front: cell.shown
                    queue: cell.queue
                    ghost: cell.ghost
                }
            }
        }

        // Hover and a window held over it: a 2 px fillHover ring inside
        // the box, over the windows and under the accent ring; colour
        // only, faded by opacity.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.fillHover
            opacity: area.hot || cell.dropHot ? 1 : 0
            visible: opacity > 0.001

            Behavior on opacity {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Inside the box, over the windows.
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
            visible: cell.shown
        }

        HubRing {
            shown: cell.keyFocus
            cornerRadius: 14
        }

        DropArea {
            id: drop

            anchors.fill: parent
            keys: ["isla-window"]
            onDropped: drop => Overview.move((drop.source as DragGhost).toplevel, cell.workspace)
        }
    }

    Row {
        x: 4
        y: cell.boxHeight + 8
        spacing: 8

        Text {
            text: cell.workspace ? "Workspace " + cell.workspace.name : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: Theme.attention
            visible: cell.attention
        }
    }
}
