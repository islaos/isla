// The Tailscale card: the head with the tailnet, the switch with this device's address, the exit node choice and the peers.
import QtQuick
import qs.control
import qs.glances.kit
import qs.glances.parts
import qs.glances.tailscale.card
import qs.services.state
import qs.services.tailscale
import "words.js" as Words

// The System card's form (HANDOFF card 420: padding 16 top, 12 sides and
// bottom, sections 12 apart, the card stagger). The head has the back
// button when the panel opened it, else the `vpn` head icon. The exit node
// and peers show while Tailscale is on (stopped, tailscaled forgets the
// peers' state). Watches tailscaled while the card shows. Keys: Tab and
// the arrows step through back, the switch and the exit nodes; Enter or
// Space acts (CardKeys).
GlanceCard {
    id: card

    // The switch stays a stop while a change runs (SwitchRow disables it
    // then), so the ring never moves under a busy toggle.
    readonly property bool switchable: Tailscale.state === "running" || Tailscale.state === "stopped"
    readonly property bool exitShown: Tailscale.on && Tailscale.exitNodes.length > 0
    readonly property string using: Tailscale.exitNode ? Tailscale.exitNode.id : ""

    implicitHeight: column.implicitHeight + 16 + 12
    focus: true
    Keys.onPressed: event => event.accepted = keys.handle(event)
    // Each open starts with no stop focused (the ring is keyboard only).
    onShownChanged: {
        keys.current = "";
        if (shown)
            forceActiveFocus();
    }

    CardKeys {
        id: keys

        stops: {
            const list = card.fromPanel ? ["back"] : [];
            if (card.switchable)
                list.push("switch");
            if (card.exitShown) {
                list.push("exit:");
                for (const p of Tailscale.exitNodes)
                    if (p.online || p.id === card.using)
                        list.push("exit:" + p.id);
            }
            return list;
        }
        onActivated: key => {
            if (key === "back")
                card.closeRequested();
            else if (key === "switch")
                Tailscale.setRunning(!Tailscale.on);
            else if (key.slice(5) !== card.using)
                Tailscale.setExitNode(key.slice(5));
        }
    }

    TailscaleWatch {
        active: card.shown
    }

    Column {
        id: column

        x: 12
        y: 16
        width: card.width - 24
        spacing: 12

        Section {
            shown: card.shown
            delay: 60

            ControlHead {
                width: parent.width
                glyph: Theme.glyph.vpn
                title: "Tailscale" // i18n: not text
                back: card.fromPanel
                backLabel: card.backLabel
                sub: Words.sub(Tailscale)
                focusIndex: keys.focusKey === "back" ? 0 : -1
                onBackRequested: card.closeRequested()
            }
        }
        Section {
            shown: card.shown
            delay: 100

            PowerGroup {
                focusKey: keys.focusKey
            }
        }
        Section {
            shown: card.shown
            delay: 140
            visible: card.exitShown

            ExitNodeGroup {
                focusKey: keys.focusKey
            }
        }
        Section {
            shown: card.shown
            delay: 180
            visible: Tailscale.on

            PeerGroup {}
        }
    }
}
