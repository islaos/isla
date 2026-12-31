pragma ComponentBehavior: Bound

// The Control center's Display page: brightness per monitor over DDC/CI (with a hint for a monitor whose EDID was lost), night light with its warmth and schedule, then Wallpaper and theme and Turn off monitors; in the Settings app (Displays) the arrangement, resolutions, scales and refresh rates first.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.display
import qs.services.state

// HANDOFF "Slice 5" and "Slice 7". Head: back (to the front, or to the
// panel when it opened here), "Display", "Night light on" or the monitor
// count, and a `tune` round button to the front. Opened from the night
// light tile's chevron, the brightness row and the hub's night light
// chip. Opening reads the monitors' modes and DDC levels again, after its
// motion (the first time, Ddc detects them in the background). Hosted by
// the Settings app (`view.embedded`) the page opens with the arrangement
// preview and each monitor's resolution, scale and refresh rate (runtime
// only).
ControlPage {
    id: page

    title: qsTrId("control.displayPage.display")
    sub: NightLight.active ? qsTrId("control.displayPage.nightLightOn") : qsTrId("control.displayPage.nMonitorS", Screens.list.length)
    trailing: Component {
        RoundButton {
            label: qsTrId("control.displayPage.controlCenter")
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    // The "scale" group exists only in the Settings app (DisplayExtras).
    sections: (embedded ? [view.keys.group("scale", page.extra?.stops ?? 0, 1, i => page.extra.activate(i), (i, dir) => page.extra.adjust(i, dir))] : []).concat([view.keys.group("bright", bright.stops.length, 1, () => {}, (i, dir) => bright.adjust(i, dir)), view.keys.group("night", night.stops, 1, i => night.activate(i), (i, dir) => night.adjust(i, dir)), view.keys.group("links", links.stops, 1, i => links.activate(i))])
    // The Settings app's monitors group, untyped: its stops and keys.
    readonly property var extra: extras.item

    // The bus map loads at once; the modes and levels are asked for once
    // the card has opened, so hyprctl and ddcutil never compete with its
    // motion.
    Component.onCompleted: Ddc.ensure()

    Timer {
        running: page.shown
        interval: 500
        onTriggered: {
            Screens.refresh();
            Ddc.refresh();
        }
    }

    // The host's component (the Settings app's DisplayExtras), so the
    // Control center never compiles those types.
    Loader {
        id: extras

        width: parent.width
        active: page.embedded
        visible: active
        sourceComponent: page.view.extras?.displays ?? null
        onLoaded: {
            item.shown = Qt.binding(() => page.shown);
            item.focusIndex = Qt.binding(() => page.view.keys.indexIn("scale"));
        }
    }

    // A keyboard pick in the extras closed a list: the keys go back to its
    // row (DisplayExtras.refocus, the "scale" group's stop).
    Connections {
        target: extras.item
        ignoreUnknownSignals: true

        function onRefocus(i: int): void {
            page.view.keys.index = i;
        }
    }

    BrightnessGroup {
        id: bright

        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("bright")
        lostHint: !page.embedded
    }

    NightGroup {
        id: night

        view: page.view
        shown: page.shown
        delay: 120
        focusIndex: page.view.keys.indexIn("night")
    }

    DisplayLinks {
        id: links

        view: page.view
        shown: page.shown
        delay: 160
        focusIndex: page.view.keys.indexIn("links")
    }
}
