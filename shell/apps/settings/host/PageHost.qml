// What an embedded page sees as its `view` in the Settings app: the Control center pages' host contract (ControlView's), answered by the app.
import QtQuick
import qs.panel.hub
import qs.services.state
import "../sections.js" as Sections

// A Control center page reads its host through `view`: the hub keys, the
// page names it goes to, its toast, and the actions that leave the
// island. Here `embedded` drops the page's head and More settings rows
// (ControlPage, MoreRow), a page name is a section (Sections.forControl:
// the Display page's Wallpaper and theme is the app's Wallpaper), and
// leaving closes the app. `wanted` and `page` let the Bluetooth services
// (Discoverable, Scan) hold the adapter for as long as the app shows its
// Bluetooth section, as they do for the Control center's page.
QtObject {
    id: host

    required property var app
    // The frame's keys, null while the app is closed (no page exists then).
    property HubKeys keys: null
    required property var deck
    required property string screenName

    readonly property bool embedded: true
    // Components the hosted pages load in place of their own extras
    // (PageComponents.extras), set by the app.
    property var extras: ({})
    readonly property bool wanted: app.wanted
    readonly property bool shown: app.shown
    // The Control center page name of the section on screen.
    readonly property string page: app.current?.control ?? app.section
    readonly property bool canGoBack: false
    readonly property string backLabel: ""
    // The app's main area scrolls the page; it never caps it.
    readonly property real maxBody: 100000

    function go(name) {
        const id = Sections.forControl(name);
        if (id !== "")
            app.go(id);
    }

    function openSettings(section) {
        app.go(section);
    }

    // A page's Esc and back close the app (it has no stack), back where
    // it was opened from; an action that leaves the island does not.
    function back() {
        SettingsApp.close();
    }

    function front() {
        SettingsApp.close();
    }

    function leave() {
        SettingsApp.dismiss();
    }

    function toast(text, actionLabel, act) {
        app.toast(text, actionLabel, act);
    }

    // The VPN card on this island, the app closed under it.
    function openVpn() {
        SettingsApp.dismiss();
        deck.open({
            key: "vpn",
            id: "vpn",
            kind: "glance",
            data: null
        });
    }
}
