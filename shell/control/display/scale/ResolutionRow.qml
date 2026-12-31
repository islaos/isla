pragma ComponentBehavior: Bound

// One monitor's Resolution in Displays: the row with the one in use, and open, the pick list of its resolutions, largest first, the native one marked and the check on the current one.
import QtQuick
import qs.control.parts
import qs.services.monitors
import qs.services.state
import qs.ui

// Sound's card pick list (CardRow): the row opens a `fill` list (padding
// 4, radius 14) that drops on the list spring (0.3 / 0.82). A pick goes
// to MonitorConfig.setResolution, which keeps the scale and rate valid,
// moves the neighbours and counts down like any other change. The group
// keeps which monitor's list is open and its keys (`focusIndex` 0 is the
// row, 1 on its resolutions while open).
Column {
    id: row

    required property string name
    required property string label
    property bool open: false
    property int focusIndex: -1

    signal toggled
    signal picked

    readonly property var options: MonitorConfig.resolutions(name)
    readonly property var config: MonitorConfig.find(name)
    readonly property string current: config ? config.width + "x" + config.height : ""

    function choose(key) {
        if (key !== current)
            MonitorConfig.setResolution(name, key);
        picked();
    }

    width: parent ? parent.width : 0

    ListRow {
        title: qsTrId("control.resolutionRow.resolution")
        trailText: row.current
        trail: row.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
        focused: row.focusIndex === 0
        onClicked: row.toggled()
    }

    Item {
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: row.open ? pick.height + 8 : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: row.Window.window
        }

        Rectangle {
            id: pick

            width: parent.width
            height: column.implicitHeight + 8
            radius: 14
            color: Theme.fill

            Accessible.role: Accessible.List
            Accessible.name: qsTrId("control.resolutionRow.resolutions").arg(row.label)

            Column {
                id: column

                x: 4
                y: 4
                width: parent.width - 8

                Repeater {
                    // Built only while open: a list of twenty modes costs
                    // nothing while closed.
                    model: row.open || drop.value > 0.5 ? row.options : []

                    delegate: ListRow {
                        required property var modelData
                        required property int index

                        compact: true
                        title: modelData.key
                        trailText: modelData.native ? qsTrId("control.resolutionRow.native") : ""
                        selected: modelData.key === row.current
                        trail: selected ? Theme.glyph.check : ""
                        trailColor: Theme.accent
                        focused: row.focusIndex === index + 1
                        onClicked: row.choose(modelData.key)
                    }
                }
            }
        }
    }
}
