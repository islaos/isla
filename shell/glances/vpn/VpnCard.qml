pragma ComponentBehavior: Bound

// The VPN card: state, optional provider switcher (NordVPN / Pritunl), power button, country or profile picker, uptime and error.
import QtQuick
import qs.glances.parts
import qs.glances.vpn.card
import qs.services.state
import qs.services.system
import qs.services.vpn
import qs.settings
import qs.ui
import "words.js" as Words

CardBody {
    id: card

    readonly property bool login: Words.needsLogin(Vpn)
    readonly property bool showPower: !Vpn.isPritunl || (Vpn.profiles.length > 0 && Vpn.authProfile === "")

    function power() {
        if (login)
            Vpn.login();
        else if (Vpn.state !== "disconnecting")
            Vpn.toggle();
    }

    function takeKeys() {
        if (!shown)
            return;
        if (Vpn.isPritunl)
            profilePicker.takeKeys();
        else if (!login)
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
        delay: 80
        visible: Vpn.hasMultiple

        Segmented {
            anchors.horizontalCenter: parent.horizontalCenter
            options: [["nordvpn", "NordVPN"], ["pritunl", "Pritunl"]]
            current: Vpn.provider
            label: "VPN provider"
            onPicked: value => Vpn.selectProvider(value)
        }
    }

    Section {
        shown: card.shown
        delay: 100
        visible: card.showPower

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
        visible: !card.login && !Vpn.isPritunl

        CountryPicker {
            id: picker

            deck: card.deck
        }
    }

    Section {
        shown: card.shown
        delay: 140
        visible: Vpn.isPritunl

        ProfilePicker {
            id: profilePicker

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
