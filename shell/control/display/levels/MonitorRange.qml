// A monitor's range control by id, as a ControlSlider row: absent unless the monitor answers it.
import QtQuick

ControlSlider {
    required property var monitor
    required property string control
    readonly property var answered: monitor?.controls[control] ?? null

    present: answered !== null
    value: answered ? answered.value : 0
    from: answered ? answered.min : 0
    to: answered ? answered.max : 100
    onPicked: next => monitor.setControl(control, next)
}
