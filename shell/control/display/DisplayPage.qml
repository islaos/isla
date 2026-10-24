pragma ComponentBehavior: Bound

// The Control center's Display page: brightness per monitor over DDC/CI, night light with its warmth and schedule, then Wallpaper and theme and Turn off monitors.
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
// motion (the first time, Ddc detects them in the background).
ControlPage {
    id: page

    title: "Display"
    sub: NightLight.active ? "Night light on" : Screens.list.length === 1 ? "1 monitor" : Screens.list.length + " monitors"
    trailing: Component {
        RoundButton {
            label: "Control center"
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [
        view.keys.group("bright", bright.stops.length, 1, () => {}, (i, dir) => bright.adjust(i, dir)),
        view.keys.group("night", night.stops, 1, i => night.activate(i), (i, dir) => night.adjust(i, dir)),
        view.keys.group("links", links.stops, 1, i => links.activate(i))
    ]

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

    BrightnessGroup {
        id: bright

        shown: page.shown
        delay: 80
        focusIndex: page.view.keys.indexIn("bright")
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
