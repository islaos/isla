pragma ComponentBehavior: Bound

// The Control center's Network page: the wired connection, Wi-Fi with the connected, known and other networks, then the VPN and More settings.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.network
import qs.services.state
import qs.services.system

// HANDOFF "Slice 2". Head: back (to the front, or to the panel when it
// opened here), "Network", the status caption ("Wired, 1 Gb/s"), and a
// `tune` round button to the front. Opened from the panel's network
// button and the Wi-Fi tile's chevron. A group whose device is missing
// stays out. Only the page on screen exists, so its scanner and its
// details query stop with it.
ControlPage {
    id: page

    title: qsTrId("control.networkPage.network")
    sub: SystemStatus.networkCaption
    trailing: Component {
        RoundButton {
            label: qsTrId("control.networkPage.controlCenter")
            glyph: Theme.glyph.tune
            onClicked: page.view.front()
        }
    }
    sections: [view.keys.group("wired", wired.link ? 1 : 0, 1, () => wired.toggle()), view.keys.group("wifi", Networks.wifi ? wifi.stopKeys.length : 0, 1, i => wifi.activate(i)), view.keys.group("links", links.stops, 1, i => links.activate(i))]

    WiredGroup {
        id: wired

        shown: page.shown && Networks.wired !== null
        delay: 80
        focused: page.view.keys.indexIn("wired") === 0
    }

    WifiGroup {
        id: wifi

        view: page.view
        shown: page.shown && Networks.wifi !== null
        delay: 120
        focusIndex: page.view.keys.indexIn("wifi")
    }

    LinksGroup {
        id: links

        view: page.view
        shown: page.shown && links.stops > 0
        delay: 160
        focusIndex: page.view.keys.indexIn("links")
    }
}
