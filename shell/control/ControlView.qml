pragma ComponentBehavior: Bound

// The Control center activity (Super+C): a card grown from the island with the quick toggles and the system pages, one page at a time.
import QtQuick
import qs.control.host
import qs.control.parts
import qs.panel.hub
import qs.pill
import qs.services.bluetooth
import qs.services.island
import qs.services.state
import qs.ui

// HANDOFF "Control center screen". `pages` maps a page name to its
// component; ControlCenter.open(deck, page) brings the screen up at one
// (one it does not have opens the front). The pages walked form `stack`:
// back and Esc pop it, and past its first page close the screen (to the
// panel when the panel opened it). Opened outside the panel at a page,
// the front sits under it. Only the page on screen exists (the one
// leaving lingers for its reveal out), so a hidden screen costs nothing.
// Keys: HubKeys over the page's sections, Tab between them, the arrows
// inside, Left and Right moving a focused slider.
Activity {
    id: view

    required property var deck
    required property string screenName

    readonly property var pages: pagesHost.map
    // The pages' host contract (shared with the Settings app's PageHost):
    // a card page, not one embedded in the app.
    readonly property bool embedded: false
    property var stack: ["front"]
    readonly property string page: stack[stack.length - 1]
    readonly property bool canGoBack: stack.length > 1 || deck.fromPanel
    readonly property string backLabel: stack.length > 1 ? deck.hub.labelFor("control") : deck.hub.backLabel
    readonly property alias keys: keys
    // The tiles' right-click menu, drawn over the screen.
    readonly property alias menu: menu
    // Room for a page's groups under the head: at most 900, and what the
    // island's window leaves (in the island's pixels, under its shadow).
    readonly property real maxBody: Math.min(900, (Window.height > 0 ? Window.height / Theme.ui - 48 : 800) - 16 - 40 - 12 - 12)
    property real pageHeight: 120
    // The page's card width (ControlPage.cardWidth: 420, 640 for wide pages).
    property real pageWidth: 420
    property var pageItem: null

    // A new page starts with the keys at its top, still lit if they were.
    function show(next) {
        stack = next;
        keys.sectionName = "";
        keys.index = 0;
    }

    function go(name) {
        if (pages[name] && name !== page)
            show(stack.concat([name]));
    }

    function back() {
        if (stack.length > 1)
            show(stack.slice(0, -1));
        else
            deck.close("esc");
    }

    // The front, as the Sound page's `tune` button goes.
    function front() {
        show(["front"]);
    }

    function toast(text) {
        toastItem.show(text);
    }

    // A page's action that leaves the island (Lock, Turn off monitors,
    // the connection editor): the screen closes first.
    function leave() {
        deck.close("action");
    }

    function openSettings(section) {
        exits.openSettings(section);
    }

    function openVpn() {
        exits.openVpn();
    }

    // ControlCenter's request for this island.
    function request(name) {
        const p = pages[name] ? name : "front";
        show(p === "front" || deck.fromPanel ? [p] : ["front", p]);
        keys.reset();
    }

    name: "control" // i18n: not text
    priority: 50
    wanted: deck.openView === "control"
    keyboard: true
    radius: 34
    implicitWidth: pageWidth
    implicitHeight: pageHeight
    onDismissRequested: deck.close("outside")
    onShownChanged: {
        toastItem.hide();
        if (shown)
            keys.forceActiveFocus();
    }
    // Closed for real: the next open starts at the front until
    // ControlCenter asks for a page, so a page left open last time
    // (Bluetooth, which holds the adapter discoverable) never comes up for
    // a moment first. A view the Control center opens inside hub.run (the
    // VPN card) comes back to the page it left, so its stack stays.
    onWantedChanged: if (!wanted) {
        if (!deck.hub.opening)
            stack = ["front"];
        Discoverable.release(view);
    }
    Component.onDestruction: Discoverable.release(view)

    Connections {
        target: ControlCenter

        function onRequested(screenName, page) {
            if (screenName === view.screenName)
                view.request(page);
        }
    }

    HubKeys {
        id: keys

        // A page's sections read its groups, which may not exist yet
        // while it loads: none until they all do.
        sections: (view.pageItem?.allSections ?? []).filter(s => s !== undefined)
        onEscapePressed: view.back()
    }

    ControlPages {
        id: pagesHost

        view: view
    }

    ControlExits {
        id: exits

        view: view
    }

    ContextMenu {
        id: menu

        panelWidth: 200
        onClosed: keys.forceActiveFocus()
    }

    CardToast {
        id: toastItem

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
    }
}
