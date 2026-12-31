// Which button the sliders adjust, while the two have their own settings.
import QtQuick
import qs.settings

Item {
    id: picker

    property string current
    property bool focused: false

    signal picked(string value)

    function move(dir) {
        seg.move(dir);
    }

    width: parent ? parent.width : 0
    implicitHeight: seg.height + 8

    Segmented {
        id: seg

        x: 12
        width: picker.width - 24
        fill: true
        label: qsTrId("settings.mousePage.buttonToAdjust")
        options: [["Left", qsTrId("settings.mousePage.leftButton")], ["Right", qsTrId("settings.mousePage.rightButton")]] // i18n: not text
        current: picker.current
        focused: picker.focused
        activeFocusOnTab: false
        onPicked: value => picker.picked(value)
    }
}
