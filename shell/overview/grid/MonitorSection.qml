pragma ComponentBehavior: Bound

// One monitor in the overview: its name (with more than one monitor) over a grid of its workspaces, four to a row.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.state
import "../overview.js" as Plan

Column {
    id: section

    // The HyprlandMonitor.
    property var monitor: null
    property bool labelled: false
    property real cell: Plan.maxCell
    property bool capturing: false
    property CaptureQueue queue: null
    property DragGhost ghost: null
    // The card's order of this section's first cell, and how many cells
    // of the card may be made by now (OverviewCard.built).
    property int first: 0
    property int built: 0

    // Its logical geometry, where Hyprland places the windows.
    readonly property var screen: monitor ? Plan.screenOf(Quickshell.screens, monitor.name) : null
    readonly property real aspect: Plan.aspectOf(screen)
    // Its workspaces, by number; held while the overview is closed, read
    // once as it is made.
    property var workspaces: monitor ? Plan.workspacesOf(Hyprland.workspaces.values, monitor) : []

    Binding on workspaces {
        when: section.capturing
        value: section.monitor ? Plan.workspacesOf(Hyprland.workspaces.values, section.monitor) : []
        restoreMode: Binding.RestoreNone
    }

    Text {
        height: Plan.labelHeight
        visible: section.labelled
        text: section.monitor ? section.monitor.name : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Grid {
        columns: Plan.columns
        columnSpacing: Plan.gap
        rowSpacing: Plan.gap

        Repeater {
            // Keeps the cells of the workspaces that stay (and their
            // captures) when one comes or goes. Held while closed, as the
            // card's shapes are (OverviewCard).
            model: ScriptModel {
                values: section.workspaces
            }

            // Each cell is made in its turn (OverviewCard.buildMore, a few
            // per frame), so building the grid never holds a frame of the
            // open; its slot keeps the cell's size meanwhile. Once made it
            // stays, whatever comes or goes before it.
            delegate: Loader {
                id: slot

                required property var modelData
                required property int index
                readonly property bool due: section.first + index < section.built

                width: section.cell
                height: Math.round(section.cell * section.aspect) + Plan.labelHeight
                active: false
                onDueChanged: if (due)
                    active = true
                Component.onCompleted: if (due)
                    active = true

                sourceComponent: WorkspaceCell {
                    workspace: slot.modelData
                    boxWidth: section.cell
                    boxHeight: Math.round(section.cell * section.aspect)
                    screen: section.screen
                    capturing: section.capturing
                    queue: section.queue
                    ghost: section.ghost
                }
            }
        }
    }
}
