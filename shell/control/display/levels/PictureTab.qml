// Picture: the color preset and gains, gamma and the monitor's low blue light.
import QtQuick
import qs.apps.settings.parts

TabGroup {
    id: tab

    readonly property string preset: monitor?.controls.colorPreset?.value ?? ""

    all: [presetRow, red, green, blue, gamma, lowBlue]

    MonitorChoice {
        id: presetRow

        monitor: tab.monitor
        control: "colorPreset"
        title: qsTrId("display.pictureTab.colorPreset")
        sub: tab.preset === "user" ? qsTrId("display.pictureTab.userKeepsItsOwn") : ""
    }

    MonitorRange {
        id: red

        monitor: tab.monitor
        control: "redGain"
        title: qsTrId("display.pictureTab.red")
    }

    MonitorRange {
        id: green

        monitor: tab.monitor
        control: "greenGain"
        title: qsTrId("display.pictureTab.green")
    }

    MonitorRange {
        id: blue

        monitor: tab.monitor
        control: "blueGain"
        title: qsTrId("display.pictureTab.blue")
    }

    Hint {
        visible: red.present && presetRow.present && tab.preset !== "user"
        text: qsTrId("display.pictureTab.movingRedGreenOrBlue")
    }

    MonitorRange {
        id: gamma

        monitor: tab.monitor
        control: "gamma"
        title: qsTrId("display.pictureTab.gamma")
        stepped: true
    }

    MonitorChoice {
        id: lowBlue

        monitor: tab.monitor
        control: "lowBlue"
        title: qsTrId("display.pictureTab.lowBlueLight")
        sub: qsTrId("display.pictureTab.inTheMonitorApart")
    }
}
