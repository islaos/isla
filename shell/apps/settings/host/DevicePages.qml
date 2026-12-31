pragma ComponentBehavior: Bound

// The Settings app's pages of a device (Mouse, Headset, Profiles), by section id, each built with the app's PageHost as its view.
import QtQuick
import qs.apps.settings.pages.headset
import qs.apps.settings.pages.mouse
import qs.apps.settings.pages.profiles

QtObject {
    id: pages

    required property var host

    readonly property var map: ({
            mouse: mouse,
            headset: headset,
            profiles: profiles
        })

    readonly property Component mouse: Component {
        MousePage {
            view: pages.host
        }
    }

    readonly property Component headset: Component {
        HeadsetPage {
            view: pages.host
        }
    }

    readonly property Component profiles: Component {
        ProfilesPage {
            view: pages.host
        }
    }
}
