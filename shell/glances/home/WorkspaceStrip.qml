pragma ComponentBehavior: Bound

// The pill's workspace numbers, with a spring-driven accent lens on the active one.
import QtQuick
import Quickshell.Hyprland
import qs.services.state
import qs.ui

// Numbers of the workspaces that exist on one monitor. An accent lens rides
// a spring to the active one and carries its own copy of the digits, so any
// digit it passes over inverts exactly where the lens covers it. A
// workspace asking for attention (Hyprland's urgent) sits on the
// attention tint with attention digits.
Item {
    id: strip

    required property var monitor

    readonly property int cell: 20
    readonly property int gap: 1
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(w => w.id > 0 && w.monitor === strip.monitor)
        .sort((a, b) => a.id - b.id)
    readonly property int activeIndex: {
        const active = monitor ? monitor.activeWorkspace : null;
        return workspaces.findIndex(w => w === active);
    }

    implicitWidth: Math.max(1, workspaces.length) * (cell + gap) - gap
    implicitHeight: cell

    Spring {
        id: lensX

        target: Math.max(0, strip.activeIndex) * (strip.cell + strip.gap)
        response: 0.36
        dampingFraction: 0.72
    }

    Row {
        spacing: strip.gap

        Repeater {
            model: strip.workspaces

            delegate: Item {
                id: slot

                required property var modelData

                width: strip.cell
                height: strip.cell

                Rectangle {
                    anchors.fill: parent
                    radius: strip.cell / 2
                    color: Theme.attentionTint
                    visible: slot.modelData.urgent
                }

                Digit {
                    width: strip.cell
                    height: strip.cell
                    workspace: slot.modelData
                    color: slot.modelData.urgent ? Theme.attention : Theme.inkDim
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + slot.modelData.id)
                }
            }
        }
    }

    Rectangle {
        id: lens

        x: lensX.value
        width: strip.cell
        height: strip.cell
        radius: height / 2
        color: Theme.accent
        clip: true
        opacity: strip.activeIndex >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Row {
            x: -lens.x
            spacing: strip.gap

            Repeater {
                model: strip.workspaces

                delegate: Digit {
                    required property var modelData

                    width: strip.cell
                    height: strip.cell
                    workspace: modelData
                    color: Theme.inkOnAccent
                }
            }
        }
    }

    component Digit: Text {
        property var workspace

        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: workspace ? workspace.id : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        renderType: Theme.textRendering
    }
}
