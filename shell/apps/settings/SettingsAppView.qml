pragma ComponentBehavior: Bound

// The Settings app: the island grown to 1000x660 with the sections' sidebar and the section's page under its heading, every page at most 640 wide.
import QtQuick
import Quickshell
import qs.apps.settings.host
import qs.pill
import qs.services.state
import "sections.js" as Sections

// HANDOFF "Slice 15". Opened through SettingsApp (the launcher, the hub's
// app row and the panel's Settings, Super+Shift+comma, Island settings,
// `isla-settings open [section]`, a More settings row). An app view like
// Calendar (priority 95, kept open on request). Its frame (SettingsFrame:
// sidebar, heading, page, keys) exists only while the app is open and for
// its reveal out, so a closed app holds nothing but this Activity. Ctrl+Tab
// and Ctrl+Page Down (Shift or Page Up back) step through the sections.
Activity {
    id: activity

    required property ShellScreen output
    // The monitor's name and size, kept as they were once it goes away
    // (each reads itself), until the island under this view goes too.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight
    required property var deck

    readonly property int baseWidth: 1000
    readonly property int baseHeight: 660
    // Like CalendarView: the monitor's height (never below 0.85), still
    // fitting it under the interface size (Theme.ui).
    property real factor: Math.min(Math.max(0.85, outputHeight / 1440), outputWidth * 0.9 / Theme.ui / baseWidth, outputHeight * 0.85 / Theme.ui / baseHeight)

    readonly property var groups: Sections.visible(SettingsApp.has)
    readonly property var all: Sections.flat(SettingsApp.has)
    readonly property var current: all.find(s => s.id === SettingsApp.page) ?? all[0]
    readonly property string section: current.id
    readonly property var frame: body.item

    function go(id) {
        if (all.some(s => s.id === id))
            SettingsApp.page = id;
    }

    // The sidebar's keyboard stop `i`: Close, then the sections.
    function pickSide(i) {
        if (i === 0)
            SettingsApp.close();
        else
            go(all[i - 1].id);
    }

    function step(dir) {
        const i = all.indexOf(current);
        go(all[(i + dir + all.length) % all.length].id);
    }

    function toast(text, actionLabel, act) {
        frame?.toast(text, actionLabel, act);
    }

    name: "settingsApp"
    priority: 95
    keyboard: true
    canKeepOpen: true
    radius: 28
    wanted: SettingsApp.screen === outputName
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: SettingsApp.dismiss()
    onShownChanged: frame?.shownChanged(shown)
    onSectionChanged: frame?.sectionChanged()
    onWantedChanged: if (!wanted)
        linger.restart()

    PageHost {
        id: host

        app: activity
        keys: activity.frame?.keys ?? null
        deck: activity.deck
        screenName: activity.outputName
    }

    readonly property PageComponents pages: PageComponents {
        host: host
    }

    Binding {
        target: host
        property: "extras"
        value: activity.pages.extras
    }

    Shortcut {
        enabled: activity.shown
        sequences: ["Ctrl+Tab", "Ctrl+PgDown"]
        onActivated: activity.step(1)
    }
    Shortcut {
        enabled: activity.shown
        sequences: ["Ctrl+Shift+Tab", "Ctrl+Backtab", "Ctrl+PgUp"]
        onActivated: activity.step(-1)
    }

    Loader {
        id: body

        anchors.fill: parent
        active: activity.wanted || linger.running
        focus: true
        sourceComponent: SettingsFrame {
            app: activity
            pages: activity.pages
        }
        onLoaded: activity.frame.shownChanged(activity.shown)
    }

    // The frame's reveal out (130 ms) plays before it goes.
    Timer {
        id: linger

        interval: 400
    }
}
