// The Control center's exits: to the Settings app and to the VPN card, each closing or handing the screen over and coming back after.
import QtQuick
import qs.control.parts
import qs.services.island
import qs.services.state

QtObject {
    id: exits

    required property var view

    // More settings: the Settings app at `section` on this monitor, the
    // screen closed under it; the app's Close reopens this page with the
    // pages walked under it (marked as opened from the panel again when
    // the panel had opened it). The deck is found again by its monitor
    // then, so a monitor gone meanwhile reopens nothing.
    function openSettings(section) {
        const name = view.screenName;
        const fromPanel = view.deck.fromPanel;
        const at = view.page;
        const was = view.stack.slice();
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
        view.deck.close("action");
        SettingsApp.open(name, section, reopen);
    }

    // The VPN card, from the Control center (deck.hub.run), so the card's
    // back, Esc, push up and key return here.
    function openVpn() {
        view.deck.hub.run(() => view.deck.open({
                key: "vpn",
                id: "vpn",
                kind: "glance",
                data: null
            }), "control");
    }
}
