pragma ComponentBehavior: Bound

// The VPN widget's Large form: the state and its switch over one button per recent country or Pritunl profile.
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.state
import qs.services.vpn
import qs.ui
import "words.js" as Words

Item {
    id: large

    property bool live: false
    // The recent countries first, then the list's own, so there is always somewhere to go.
    readonly property var places: {
        const all = Vpn.isPritunl ? Array.from(Vpn.profiles, p => p.id) : Array.from(Vpn.recent).concat(Array.from(Vpn.countries, c => c.id));
        return all.filter((id, i) => all.indexOf(id) === i).slice(0, 3);
    }

    VpnWatch {
        active: large.live
    }

    WideLine {
        width: parent.width
        height: 72
        glyph: Words.shield(Vpn)
        glyphColor: Vpn.on ? Theme.success : Theme.ink
        title: Words.title(Vpn)
        sub: Words.sub(Vpn)

        CircleButton {
            diameter: 32
            on: Vpn.on
            glyph: Words.glyph("power") // i18n: not text
            label: Words.power(Vpn)
            onClicked: Vpn.toggle()
        }
    }

    Row {
        x: 14
        y: 88
        spacing: 6

        Repeater {
            model: large.places

            delegate: PillButton {
                required property var modelData

                width: (large.width - 28 - 6 * (large.places.length - 1)) / large.places.length
                text: Vpn.name(modelData)
                label: qsTrId("glances.vpnPlaces.connectTo").arg(Vpn.name(modelData))
                tinted: Vpn.on && Vpn.countryId === modelData
                clip: true
                onClicked: Vpn.connect(modelData)
            }
        }
    }
}
