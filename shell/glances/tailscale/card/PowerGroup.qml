// The Tailscale card's first group: the switch that turns it on or off, with this device's name and address, and why it cannot change from here when it cannot.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.services.tailscale
import "../words.js" as Words

// The switch works while tailscaled is running or stopped; logged out or
// waiting for approval, a dim line says what to do instead. Changes need
// root or tailscaled's operator: the prefs say who that is, so the hint
// shows before a try (dim) and after a refusal (in the danger colour).
GroupFrame {
    id: group

    // The card's keyboard stop ("switch" rings the switch).
    property string focusKey

    readonly property bool switchable: Tailscale.state === "running" || Tailscale.state === "stopped"

    SwitchRow {
        glyph: Theme.glyph.vpn
        glyphColor: Tailscale.on ? Theme.accent : Theme.ink
        title: "Tailscale" // i18n: not text
        sub: Words.powerLine(Tailscale)
        checked: Tailscale.on
        available: group.switchable && Tailscale.busy === ""
        focused: group.focusKey === "switch"
        onToggled: value => Tailscale.setRunning(value)
    }

    Note {
        text: Words.blocked(Tailscale)
    }

    Note {
        text: Tailscale.operator || Tailscale.denied ? "" : Words.operatorHint()
    }

    Item {
        width: parent.width
        height: visible ? refusal.implicitHeight + 20 : 0
        visible: Tailscale.denied || Tailscale.error !== ""

        ErrorLine {
            id: refusal

            x: 12
            y: 8
            width: parent.width - 24
            text: Tailscale.denied ? Words.operatorHint() : Tailscale.error
        }
    }

    component Note: Text {
        x: 12
        width: parent.width - 24
        visible: text !== ""
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        lineHeight: 1.5
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
