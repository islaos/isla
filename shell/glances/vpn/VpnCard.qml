pragma ComponentBehavior: Bound

// The VPN card: the state, the power button, the country list with its search, how long it has been on, and the last error; Log in while NordVPN is logged out.
import QtQuick
import qs.glances.parts
import qs.glances.vpn.card
import qs.services.state
import qs.services.system
import qs.services.vpn
import qs.ui
import "words.js" as Words

// 420 wide, radius 34 (CardBody). The head says where it is on or what
// Turn on picks; the power button spans the card (accent while off); the
// picker connects to a country on a click or Enter, and takes the keys when
// the card opens. Logged out, the button is Log in and the picker goes.
CardBody {
    id: card

    readonly property bool login: Words.needsLogin(Vpn)

    function power() {
        if (login)
            Vpn.login();
        else if (Vpn.state !== "disconnecting")
            Vpn.toggle();
    }

    function takeKeys() {
        if (shown && !login)
            picker.takeKeys();
    }

    onShownChanged: {
        if (shown)
            Vpn.refresh();
        Qt.callLater(takeKeys);
    }
    onLoginChanged: Qt.callLater(takeKeys)

    VpnWatch {
        active: card.shown
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: Words.shield(Vpn)
            title: Words.title(Vpn)
            sub: Words.sub(Vpn)
            back: card.fromPanel
            onFold: card.closeRequested()
        }
    }

    Section {
        shown: card.shown
        delay: 100

        PillButton {
            width: parent.width
            size: "pill"
            accent: card.login || Vpn.state === "off"
            glyph: Words.glyph(card.login ? "login" : "power")
            text: card.login ? "Log in" : Words.power(Vpn)
            onClicked: card.power()
        }
    }

    Section {
        shown: card.shown
        delay: 140
        visible: !card.login

        CountryPicker {
            id: picker

            deck: card.deck
        }
    }

    Section {
        shown: card.shown
        delay: 180
        visible: Vpn.on

        Foot {
            glyph: Words.glyph("clock")
            text: Words.connectedFor(Vpn.since, Clock.now.getTime())
            note: Vpn.server
        }
    }

    Section {
        shown: card.shown
        delay: 180
        visible: Vpn.error !== ""

        Row {
            x: 4
            width: parent.width - 8
            spacing: 8

            Glyph {
                size: 16
                color: Theme.danger
                text: Words.glyph("alert")
            }
            Label {
                width: parent.width - 24
                size: 12.5
                color: Theme.danger
                wrapMode: Text.Wrap
                text: Vpn.error
            }
        }
    }
}
