pragma ComponentBehavior: Bound

// One monitor's rows under the Displays group: its name, resolution, scale and refresh rate; the group keeps the stops and the choices.
import QtQuick
import qs.control.display
import qs.control.display.monitor
import qs.services.monitors
import qs.services.state
import qs.settings

Column {
    id: monitor

    required property var group
    required property var modelData
    readonly property var config: MonitorConfig.find(modelData.name)

    width: parent.width

    InfoRow {
        glyph: Theme.glyph.monitor
        title: monitor.modelData.label
        sub: monitor.modelData.sub
    }

    ModeHint {
        visible: monitor.modelData.lost !== ""
        mode: monitor.modelData.lost
    }

    ResolutionRow {
        visible: monitor.group.picks(monitor.modelData)
        name: monitor.modelData.name
        label: monitor.modelData.label
        open: monitor.group.openName === monitor.modelData.name
        focusIndex: monitor.group.resFocus(monitor.modelData.name)
        onToggled: monitor.group.openName = monitor.group.openName === monitor.modelData.name ? "" : monitor.modelData.name
        onPicked: monitor.group.openName = ""
    }

    InfoRow {
        visible: monitor.modelData.lost === "" && !monitor.group.picks(monitor.modelData)
        indent: true
        title: qsTrId("control.monitorRows.resolution")
        sub: qsTrId("control.monitorRows.theOnlyOneItReports").arg(monitor.group.current(monitor.modelData.name))
    }

    InfoRow {
        indent: true
        title: qsTrId("control.monitorRows.scale")

        Segmented {
            label: qsTrId("control.monitorRows.scale2").arg(monitor.modelData.label)
            options: monitor.group.scaleOptions(monitor.modelData.name)
            current: monitor.config ? monitor.group.nearest(options, monitor.config.scale) : 1
            focused: monitor.group.focusOf("scale", monitor.modelData.name)
            onPicked: value => monitor.group.pick("scale", monitor.modelData.name, value)
        }
    }

    InfoRow {
        visible: rates.options.length > 1
        indent: true
        title: qsTrId("control.monitorRows.refreshRate")

        Segmented {
            id: rates

            label: qsTrId("control.monitorRows.refreshRate2").arg(monitor.modelData.label)
            options: monitor.group.rateOptions(monitor.modelData.name)
            current: monitor.config ? Math.round(monitor.config.refreshRate) : 0
            focused: monitor.group.focusOf("rate", monitor.modelData.name)
            onPicked: value => monitor.group.pick("rate", monitor.modelData.name, value)
        }
    }
}
