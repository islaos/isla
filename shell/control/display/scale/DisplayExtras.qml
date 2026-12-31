// What the Settings app's Displays shows above the Display page: the monitor picker, its brightness and contrast, and its Picture, Gaming and Screen tabs.
import QtQuick
import qs.control.display.levels
import qs.services.display
import qs.services.monitors

// The Settings app hosts it (PageComponents.extras, through the host's
// `extras`), so the Control center's Display page never compiles these
// types nor touches MonitorConfig. The hyprctl read waits 500 ms after
// `shown`, past the app's open motion. The picker starts on the monitor
// Settings is on. `sections(keys)` are the page's keys groups, "scale" the
// Screen rows'; `refocus(i)` asks the page to put its keys on stop `i` of
// that one.
Column {
    id: extras

    property bool shown: false
    property var keys: null
    property string screenName
    property string chosen
    readonly property string picked: Screens.list.some(s => s.name === chosen) ? chosen : screenName

    signal refocus(int i)

    function sections(hub) {
        // i18n: not text
        return [hub.group("picker", picker.pickable ? 1 : 0, 1, () => {}, (i, dir) => picker.move(dir)), hub.group("levels", pane.levelsGroup.stops, 1, () => {}, (i, dir) => pane.levelsGroup.adjust(i, dir)), hub.group("tabs", pane.tabStops, 1, () => {}, (i, dir) => pane.moveTab(dir)), hub.group("tab", pane.tabGroup?.stops ?? 0, 1, i => pane.tabGroup.activate(i), (i, dir) => pane.tabGroup.adjust(i, dir)), hub.group("scale", screen.visible ? scale.stops : 0, 1, i => scale.activate(i), (i, dir) => scale.adjust(i, dir))];
    }

    function at(section) {
        return keys ? keys.indexIn(section) : -1;
    }

    spacing: 12

    Timer {
        running: extras.shown
        interval: 500
        onTriggered: MonitorConfig.refresh()
    }

    Arrangement {
        id: picker

        picked: extras.picked
        focused: extras.at("picker") === 0
        shown: extras.shown
        delay: 60
        onPick: name => extras.chosen = name
    }

    MonitorPane {
        id: pane

        width: parent.width
        monitor: Ddc.monitors.find(m => m.name === extras.picked) ?? null
        name: Screens.label(extras.picked)
        shown: extras.shown
        levelsFocus: extras.at("levels")
        tabsFocus: extras.at("tabs")
        tabFocus: extras.at("tab")
    }

    Column {
        id: screen

        width: parent.width
        visible: pane.screenTab

        ScaleGroup {
            id: scale

            only: extras.picked
            shown: extras.shown && screen.visible
            delay: 70
            focusIndex: extras.at("scale")
            onRefocus: i => extras.refocus(i)
        }
    }
}
