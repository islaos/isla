pragma ComponentBehavior: Bound

// The Settings app's own pages (the ones the Control center does not have), by section id, each built with the app's PageHost as its view.
import QtQuick
import qs.apps.settings.pages.about
import qs.apps.settings.pages.camera
import qs.apps.settings.pages.features
import qs.apps.settings.pages.focus
import qs.apps.settings.pages.games
import qs.apps.settings.pages.island
import qs.apps.settings.pages.keyboard
import qs.apps.settings.pages.location
import qs.apps.settings.pages.lockidle
import qs.apps.settings.pages.mail
import qs.apps.settings.pages.plugins
import qs.apps.settings.pages.apps
import qs.apps.settings.pages.privacy

QtObject {
    id: pages

    required property var host

    readonly property var map: ({
            apps: apps,
            camera: camera,
            games: games,
            location: location,
            lockidle: lockidle,
            focus: focus,
            keyboard: keyboard,
            privacy: privacy,
            island: island,
            mail: mail,
            features: features,
            plugins: plugins,
            about: about
        })

    readonly property Component apps: Component {
        AppsPage {
            view: pages.host
        }
    }

    readonly property Component camera: Component {
        CameraPage {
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

    readonly property Component plugins: Component {
        PluginsPage {
            view: pages.host
        }
    }

    readonly property Component about: Component {
        AboutPage {
            view: pages.host
        }
    }
}
