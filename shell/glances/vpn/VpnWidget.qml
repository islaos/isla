pragma ComponentBehavior: Bound

// The VPN widget: on or off in place, where it goes, and recent countries at Large.
import QtQuick
import qs.glances.parts.widget
import qs.services.state
import qs.services.vpn
import qs.ui
import "words.js" as Words

SizedWidget {
    id: widget

    smallForm: Component {
        Item {
            TileStat {
                glyph: Words.shield(Vpn)
                glyphColor: Vpn.on ? Theme.success : Theme.ink
                value: Words.short(Vpn)
                title: "VPN" // i18n: not text
            }

            TileTap {
                label: "VPN, " + Words.power(Vpn) // i18n: not text
                onClicked: Vpn.toggle()
            }
        }
    }

    wideForm: Component {
        WideLine {
            glyph: Words.shield(Vpn)
            glyphColor: Vpn.on ? Theme.success : Theme.ink
            title: Words.title(Vpn)
            sub: Vpn.providerName

            CircleButton {
                diameter: 32
                on: Vpn.on
                glyph: Words.glyph("power") // i18n: not text
                label: Words.power(Vpn)
                onClicked: Vpn.toggle()
            }
        }
    }

    largeForm: Component {
        VpnPlaces {
            live: widget.live
        }
    }
}
