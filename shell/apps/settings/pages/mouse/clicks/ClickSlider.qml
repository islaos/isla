// A mouse's range control by id as a stepped slider row: absent unless the mouse answers it.
import QtQuick
import qs.control.display.levels

ControlSlider {
    required property var device
    required property string control
    readonly property var answered: device?.controls[control] ?? null

    present: answered !== null
    value: answered ? answered.value : 0
    from: answered ? answered.min : 0
    to: answered ? answered.max : 1
    stepped: true
    sliderAt: 148
}
