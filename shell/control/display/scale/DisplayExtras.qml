// What the Settings app's Displays shows above the Display page: the arrangement preview, then each monitor's resolution, scale and refresh rate with Keep; it reads the monitors once the open has settled.
import QtQuick
import qs.services.monitors

// The Settings app hosts it (PageComponents.extras, through the host's
// `extras`), so the Control center's Display page never compiles these
// types nor touches
// MonitorConfig. The hyprctl read waits 500 ms after `shown`, past the
// app's open motion. `stops`, activate(i) and adjust(i, dir) are the
// page's "scale" keys group; `refocus(i)` asks the page to put its keys
// on stop `i`.
Column {
    id: extras

    property bool shown: false
    property int focusIndex: -1

    signal refocus(int i)

    readonly property int stops: scale.stops

    function activate(i) {
        scale.activate(i);
    }

    function adjust(i, dir) {
        return scale.adjust(i, dir);
    }

    spacing: 12

    Timer {
        running: extras.shown
        interval: 500
        onTriggered: MonitorConfig.refresh()
    }

    Arrangement {
        shown: extras.shown
        delay: 60
    }

    ScaleGroup {
        id: scale

        shown: extras.shown
        delay: 70
        focusIndex: extras.focusIndex
        onRefocus: i => extras.refocus(i)
    }
}
