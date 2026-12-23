// The Tailscale glance: its state, exit node and peer count in the pill and a bubble, the card with on and off, the exit node and the peers, its quick actions.
import QtQuick
import qs.glances.kit
import qs.services.state
import qs.services.tailscale
import "actions.js" as Actions

// Shown wherever tailscaled runs (its socket is there, Tailscale.present),
// as the VPN glance is wherever NordVPN is installed: on Home always, in
// the pill once the user puts it there. Its views watch tailscaled only
// while they are on screen (TailscaleWatch).
GlanceDef {
    name: "tailscale" // i18n: not text
    label: "Tailscale" // i18n: not text
    glyph: Theme.glyph.vpn
    available: Tailscale.present
    row: Component {
        TailscaleRow {}
    }
    mini: Component {
        TailscaleMini {}
    }
    card: Component {
        TailscaleCard {}
    }

    function menuHead(entry) {
        return Actions.head(Tailscale, Theme.glyph);
    }

    function actions(entry) {
        return Actions.rows(Tailscale, Theme.glyph);
    }
}
