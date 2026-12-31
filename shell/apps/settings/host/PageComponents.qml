pragma ComponentBehavior: Bound

// Every Settings app section's page, by section id: the Control center's own pages and the app's, each built with the app's PageHost as its view.
import QtQuick
import qs.appearance
import qs.control.bluetooth
import qs.control.bluetooth.more
import qs.control.display
import qs.control.display.scale
import qs.control.network
import qs.control.power
import qs.control.sound
import qs.control.sound.more
import qs.wallpaper

// No second implementation of a page: Network, Bluetooth, Sound, Power,
// Appearance and Wallpaper are the Control center's, and Displays is its
// Display page, which shows the arrangement, refresh rate and scale only
// here (`view.embedded`).
QtObject {
    id: pages

    required property var host

    // The pages only the app has.
    readonly property AppPages app: AppPages {
        host: pages.host
    }

    readonly property DevicePages devices: DevicePages {
        host: pages.host
    }

    readonly property var map: Object.assign({}, app.map, devices.map, {
        network: network,
        bluetooth: bluetooth,
        sound: sound,
        displays: displays,
        power: power,
        appearance: appearance,
        wallpaper: wallpaper
    })

    readonly property Component network: Component {
        NetworkPage {
            view: pages.host
        }
    }
    readonly property Component bluetooth: Component {
        BluetoothPage {
            view: pages.host
        }
    }
    readonly property Component sound: Component {
        SoundPage {
            view: pages.host
        }
    }
    readonly property Component displays: Component {
        DisplayPage {
            view: pages.host
        }
    }
    // What the app adds to the Control center's pages it hosts
    // (PageHost.extras): only this file names their types.
    readonly property var extras: ({
            displays: displayExtras,
            sound: cardsExtras,
            bluetooth: adapterExtras
        })
    readonly property Component displayExtras: Component {
        DisplayExtras {}
    }
    readonly property Component cardsExtras: Component {
        CardsGroup {}
    }
    readonly property Component adapterExtras: Component {
        AdapterMore {}
    }

    readonly property Component power: Component {
        PowerPage {
            view: pages.host
        }
    }
    readonly property Component appearance: Component {
        AppearancePage {
            view: pages.host
        }
    }
    readonly property Component wallpaper: Component {
        WallpaperPage {
            view: pages.host
        }
    }
}
