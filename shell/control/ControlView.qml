pragma ComponentBehavior: Bound

// The Control center activity (Super+C): a card grown from the island with the quick toggles and the system pages, one page at a time.
import QtQuick
import qs.control.bluetooth
import qs.control.display
import qs.control.network
import qs.control.parts
import qs.control.power
import qs.control.sound
import qs.panel.hub
import qs.pill
import qs.services.bluetooth
import qs.services.island
import qs.services.state
import qs.wallhaven
import qs.wallpaper
import qs.workshop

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

    readonly property var pages: ({
            front: frontPage,
            sound: soundPage,
            network: networkPage,
            bluetooth: bluetoothPage,
            power: powerPage,
            display: displayPage,
            wallpaper: wallpaperPage,
            wallhaven: wallhavenPage,
            workshop: workshopPage
        })
    // The pages' host contract (shared with the Settings app's PageHost):
    // a card page, not one embedded in the app.
    readonly property bool embedded: false
    property var stack: ["front"]
    readonly property string page: stack[stack.length - 1]
    readonly property bool canGoBack: stack.length > 1 || deck.fromPanel
    readonly property string backLabel: stack.length > 1 ? deck.hub.labelFor("control") : deck.hub.backLabel
    readonly property alias keys: keys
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

    // More settings: the Settings app at `section` on this monitor, the
    // screen closed under it; the app's Close reopens this page with the
    // pages walked under it (marked as opened from the panel again when
    // the panel had opened it). The deck is found again by its monitor
    // then, so a monitor gone meanwhile reopens nothing.
    function openSettings(section) {
        const name = screenName;
        const fromPanel = deck.fromPanel;
        const at = page;
        const was = stack.slice();
        const reopen = () => {
            const d = Decks.deck(name);
            if (!d)
                return;
            if (fromPanel)
                d.hub.run(() => ControlCenter.open(d, at));
            else
                ControlCenter.open(d, at);
            if (view.deck === d)
                view.show(was);
        };
        deck.close("action");
        SettingsApp.open(name, section, reopen);
    }

    // The VPN card, from the Control center (deck.hub.run), so the card's
    // back, Esc, push up and key return here.
    function openVpn() {
        deck.hub.run(() => deck.open({
                key: "vpn",
                id: "vpn",
                kind: "glance",
                data: null
            }), "control");
    }

    // ControlCenter's request for this island.
    function request(name) {
        const p = pages[name] ? name : "front";
        show(p === "front" || deck.fromPanel ? [p] : ["front", p]);
        keys.reset();
    }

    name: "control"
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

    Component {
        id: frontPage

        FrontPage {
            view: view
        }
    }

    Component {
        id: soundPage

        SoundPage {
            view: view
        }
    }

    Component {
        id: networkPage

        NetworkPage {
            view: view
        }
    }

    Component {
        id: bluetoothPage

        BluetoothPage {
            view: view
        }
    }

    Component {
        id: displayPage

        DisplayPage {
            view: view
        }
    }

    Component {
        id: wallpaperPage

        WallpaperPage {
            view: view
        }
    }

    Component {
        id: wallhavenPage

        WallhavenPage {
            view: view
        }
    }

    Component {
        id: workshopPage

        WorkshopPage {
            view: view
        }
    }

    Component {
        id: powerPage

        PowerPage {
            view: view
        }
    }

    Repeater {
        model: Object.keys(view.pages)

        delegate: Loader {
            id: slot

            required property string modelData
            readonly property bool live: view.shown && view.page === modelData
            property bool lingering: false

            width: view.width
            height: view.height
            active: live || lingering
            sourceComponent: view.pages[modelData]
            onLiveChanged: {
                lingering = !live;
                if (!live)
                    linger.restart();
            }
            onLoaded: item.shown = Qt.binding(() => slot.live)

            Binding {
                when: slot.live && slot.item !== null
                target: view
                property: "pageItem"
                value: slot.item
            }
            Binding {
                when: slot.live && slot.item !== null
                target: view
                property: "pageHeight"
                value: (slot.item as Item)?.implicitHeight ?? 120
            }
            // Left as it is when the page goes: two pages of the same width
            // would otherwise have the leaving one restore the width it
            // found (420) over the one the arriving page just wrote.
            Binding {
                when: slot.live && slot.item !== null
                target: view
                property: "pageWidth"
                value: (slot.item as ControlPage)?.cardWidth ?? 420
                restoreMode: Binding.RestoreNone
            }

            Timer {
                id: linger

                interval: 160
                onTriggered: slot.lingering = false
            }
        }
    }

    CardToast {
        id: toastItem

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
    }
}
