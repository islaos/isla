// Gaming: game mode, overdrive, shadow control, game color, crosshair and frame counter.
import QtQuick
import "words.js" as Words

TabGroup {
    id: tab

    all: [mode, overdrive, shadow, vivid, crosshair, counter]

    MonitorChoice {
        id: mode

        monitor: tab.monitor
        control: "gameMode"
        title: qsTrId("display.gamingTab.gameMode")
        sub: Words.gameMode(mode.answered?.value)
    }

    MonitorChoice {
        id: overdrive

        monitor: tab.monitor
        control: "overdrive"
        title: qsTrId("display.gamingTab.overdrive")
        sub: qsTrId("display.gamingTab.fasterPixels")
    }

    MonitorRange {
        id: shadow

        monitor: tab.monitor
        control: "shadowControl"
        title: qsTrId("display.gamingTab.shadowControl")
    }

    MonitorRange {
        id: vivid

        monitor: tab.monitor
        control: "gameColor"
        title: qsTrId("display.gamingTab.gameColor")
    }

    CrosshairRow {
        id: crosshair

        monitor: tab.monitor
    }

    MonitorChoice {
        id: counter

        monitor: tab.monitor
        control: "frameCounter"
        title: qsTrId("display.gamingTab.frameCounter")
        sub: qsTrId("display.gamingTab.showsItsRefreshRate")
    }
}
