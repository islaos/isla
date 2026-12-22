pragma ComponentBehavior: Bound

// The VPN card's error line: a danger alert glyph and the wrapped message.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui
import "../words.js" as Words

Row {
    x: 4
    width: parent.width - 8
    spacing: 8

    Glyph {
        size: 16
        color: Theme.danger
        text: Words.glyph("alert") // i18n: not text
    }
    Label {
        width: parent.width - 24
        size: 12.5
        color: Theme.danger
        wrapMode: Text.Wrap
        text: Words.failure(Vpn.error)
    }
}
