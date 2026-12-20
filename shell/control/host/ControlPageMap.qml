pragma ComponentBehavior: Bound

// The Control center's pages as components, keyed by name for ControlView.pages and the page slots.
import QtQuick
import qs.control
import qs.control.bluetooth
import qs.control.display
import qs.control.network
import qs.control.power
import qs.control.sound
import qs.wallhaven
import qs.wallpaper
import qs.workshop

// The order is the Repeater's: front first. Every page takes the view.
QtObject {
    id: pageMap

    required property var view

    readonly property var map: ({
            front: frontPage,
            sound: soundPage,
            network: networkPage,
            bluetooth: bluetoothPage,
            power: powerPage,
            display: displayPage,
            wallpaper: wallpaperPage,
            wallhaven: wallhavenPage,
            workshop: workshopPage
        })

    readonly property Component frontPage: Component {
        FrontPage {
            view: pageMap.view
        }
    }
    readonly property Component soundPage: Component {
        SoundPage {
            view: pageMap.view
        }
    }
    readonly property Component networkPage: Component {
        NetworkPage {
            view: pageMap.view
        }
    }
    readonly property Component bluetoothPage: Component {
        BluetoothPage {
            view: pageMap.view
        }
    }
    readonly property Component displayPage: Component {
        DisplayPage {
            view: pageMap.view
        }
    }
    readonly property Component wallpaperPage: Component {
        WallpaperPage {
            view: pageMap.view
        }
    }
    readonly property Component wallhavenPage: Component {
        WallhavenPage {
            view: pageMap.view
        }
    }
    readonly property Component workshopPage: Component {
        WorkshopPage {
            view: pageMap.view
        }
    }
    readonly property Component powerPage: Component {
        PowerPage {
            view: pageMap.view
        }
    }
}
