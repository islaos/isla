// The monitor's crosshair: a small preview of it beside its switch.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state
import qs.settings

InfoRow {
    id: row

    required property var monitor
    property bool focused: false
    readonly property var answered: monitor?.controls.crosshair ?? null
    readonly property bool present: answered !== null
    readonly property bool on: answered?.value === true

    function adjust(dir) {
    }

    function press() {
        toggle.flip();
    }

    visible: present
    title: qsTrId("display.crosshairRow.crosshair")
    sub: qsTrId("display.crosshairRow.drawnByTheMonitor")
    wrapsSub: true

    Row {
        spacing: 12

        Rectangle {
            width: 44
            height: 28
            radius: 8
            color: Theme.fill

            Repeater {
                model: row.on ? [[12, 2], [2, 12]] : []

                delegate: Rectangle {
                    required property var modelData

                    anchors.centerIn: parent
                    width: modelData[0]
                    height: modelData[1]
                    color: Theme.danger
                }
            }
        }

        Toggle {
            id: toggle

            anchors.verticalCenter: parent.verticalCenter
            checked: row.on
            label: row.title
            activeFocusOnTab: false
            onToggled: value => row.monitor.setControl("crosshair", value)

            Ring {
                shown: row.focused
                cornerRadius: 11
            }
        }
    }
}
