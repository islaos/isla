pragma ComponentBehavior: Bound

// The picked monitor's own settings in Displays: brightness and contrast, the tabs, and the Picture or Gaming group.
import QtQuick
import qs.services.display
import qs.settings

// Driven only by what the monitor answered: only brightness and contrast
// (`basic`) means no tabs, and a tab with no control is left out. The
// Screen tab is the app's (`screenTab`, its rows below). A full read is
// asked 500 ms after the page shows, past its motion, and as the picked
// monitor changes.
Column {
    id: pane

    required property var monitor
    property string name
    property bool shown: false
    // The sections' focused stops, -1 for none.
    property int levelsFocus: -1
    property int tabsFocus: -1
    property int tabFocus: -1

    readonly property var ids: Object.keys(monitor?.controls ?? {})
    readonly property bool scanned: levels.answering && monitor.store.scanned
    readonly property bool basic: scanned && ids.every(id => id === "brightness" || id === "contrast")
    readonly property var tabs: [["picture", qsTrId("display.monitorPane.picture"), ["colorPreset", "redGain", "gamma", "lowBlue"]], ["gaming", qsTrId("display.monitorPane.gaming"), ["gameMode", "overdrive", "shadowControl", "gameColor", "crosshair", "frameCounter"]], ["screen", qsTrId("display.monitorPane.screen"), []]].filter(t => t[0] === "screen" || t[2].some(id => ids.includes(id)))
    readonly property string tab: tabs.some(t => t[0] === Ddc.tab) ? Ddc.tab : tabs[0][0]
    readonly property bool tabbed: scanned && !basic
    readonly property bool screenTab: tabbed ? tab === "screen" : basic || (Ddc.ready && !levels.answering && !levels.waiting)
    readonly property var levelsGroup: levels
    readonly property var tabGroup: body.item
    readonly property int tabStops: tabbed ? 1 : 0

    property bool settled: false
    readonly property bool askable: settled && (monitor?.answers ?? false)

    function moveTab(dir) {
        choice.move(dir);
    }

    onAskableChanged: if (askable)
        monitor.readAll()
    onMonitorChanged: if (askable)
        monitor.readAll()

    spacing: 12

    Timer {
        running: pane.shown
        interval: 500
        onTriggered: pane.settled = true
    }

    LevelsGroup {
        id: levels

        monitor: pane.monitor
        name: pane.name
        basic: pane.basic
        shown: pane.shown
        delay: 80
        focusIndex: pane.levelsFocus
    }

    Segmented {
        id: choice

        width: parent.width
        visible: pane.tabbed
        fill: true
        label: qsTrId("display.monitorPane.monitorSettings")
        options: pane.tabbed ? pane.tabs.map(t => [t[0], t[1]]) : []
        current: pane.tab
        focused: pane.tabsFocus === 0
        activeFocusOnTab: false
        onPicked: value => Ddc.tab = value
    }

    Loader {
        id: body

        width: parent.width
        active: pane.tabbed && pane.tab !== "screen"
        visible: active
        source: pane.tab === "gaming" ? "GamingTab.qml" : "PictureTab.qml" // i18n: not text
        onLoaded: {
            item.monitor = Qt.binding(() => pane.monitor);
            item.focusIndex = Qt.binding(() => pane.tabFocus);
            item.levelDragged = Qt.binding(() => levels.dragging);
            item.shown = Qt.binding(() => pane.shown);
        }
    }
}
