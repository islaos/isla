pragma ComponentBehavior: Bound

// Every Settings app section's page, by section id: the Control center's own pages and the app's, each built with the app's PageHost as its view.
import QtQuick
import qs.appearance
import qs.apps.settings.pages.about
import qs.apps.settings.pages.features
import qs.apps.settings.pages.focus
import qs.apps.settings.pages.games
import qs.apps.settings.pages.island
import qs.apps.settings.pages.keyboard
import qs.apps.settings.pages.location
import qs.apps.settings.pages.lockidle
import qs.apps.settings.pages.mail
import qs.apps.settings.pages.privacy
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

    readonly property var map: ({
            network: network,
            bluetooth: bluetooth,
            sound: sound,
            displays: displays,
            power: power,
            games: games,
            location: location,
            appearance: appearance,
            wallpaper: wallpaper,
            lockidle: lockidle,
            focus: focus,
            keyboard: keyboard,
            privacy: privacy,
            island: island,
            mail: mail,
            features: features,
            about: about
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
    readonly property Component games: Component {
        GamesPage {
            view: pages.host
        }
    }
    readonly property Component location: Component {
        LocationPage {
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
    readonly property Component lockidle: Component {
        LockIdlePage {
            view: pages.host
        }
    }
    readonly property Component focus: Component {
        FocusPage {
            view: pages.host
        }
    }
    readonly property Component keyboard: Component {
        KeyboardPage {
            view: pages.host
        }
    }
    readonly property Component privacy: Component {
        PrivacyPage {
            view: pages.host
        }
    }
    readonly property Component island: Component {
        IslandPage {
            view: pages.host
        }
    }
    readonly property Component mail: Component {
        MailPage {
            view: pages.host
        }
    }
    readonly property Component features: Component {
        FeaturesPage {
            view: pages.host
        }
    }
    readonly property Component about: Component {
        AboutPage {
            view: pages.host
        }
    }
}
