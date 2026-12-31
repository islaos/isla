pragma Singleton

// The Settings app's state: the monitor it is open on, its section and where its Close returns, opened from the launcher, Super+Shift+comma, `isla-settings`, the panel's Settings, Island settings and every More settings row.
import QtQuick
import Quickshell
import qs.services.display
import qs.services.peripherals

// One app view at a time, like the calendar: opening closes the launcher
// and every other app (IslaState.closeApps), and any of those opening
// closes this one (IslaState.appsClosing). `page` is a section id of
// apps/settings/sections.js; one it does not know keeps the last section.
// Opened from a view (the panel, the Control center), `back` reopens it:
// close() (Close, Esc, the keybind) runs it once the app is gone, while
// dismiss() (a click outside, another app, an action that leaves) does
// not, as a click outside a card opened from the panel closes the island.
Singleton {
    id: root

    // Output the app is open on; empty when closed.
    property string screen: ""
    property string page: "network"
    // What the host has for the sections that need it (sections.js
    // `needs`): "lock" while Isla's lock screen runs (ISLA_LOCKER).
    readonly property var has: (Quickshell.env("ISLA_LOCKER") ? ["lock"] : []).concat(IslaState.appsEnabled.mail ? ["mail"] : []).concat(devices).concat(profiles) // i18n: not text
    // "mouse" and "headset" while one is found, or its page is on screen.
    readonly property var devices: ["mouse", "headset"].filter(kind => page === kind || Peripherals.devices.some(d => d.kind === kind))
    // While any monitor or device answers a control. No detect for this:
    // the monitors count once something else has read the bus map.
    readonly property var profiles: page === "profiles" || Peripherals.devices.some(d => Object.keys(d.controls).length > 0) || Ddc.monitors.some(m => m.answers) ? ["profiles"] : [] // i18n: not text
    // Reopens the view the app was opened from, or null.
    property var back: null

    function open(where, section, from) {
        IslaState.closeApps("settings");
        back = from ?? null;
        if (section)
            page = section;
        screen = IslaState.targetScreen(where);
    }

    // Later, so the view reopens once the app has left the island.
    function close() {
        const to = back;
        dismiss();
        if (to)
            Qt.callLater(to);
    }

    function dismiss() {
        back = null;
        screen = "";
    }

    function toggle(where) {
        if (screen !== "")
            close();
        else
            open(where, "");
    }

    Connections {
        target: IslaState

        function onAppsClosing(keep) {
            if (keep !== "settings")
                root.dismiss();
        }
    }
}
