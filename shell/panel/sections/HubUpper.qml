// The hub's upper sections: what is live, the media card, the glance tiles and the apps.
import QtQuick
import qs.panel
import qs.notifications
import qs.panel.hub
import qs.panel.hub.live
import qs.pill
import qs.services.system
import qs.ui

// Laid over the whole panel; `panel` is the hub that owns the state, the keys and the menus.
Item {
    id: part

    required property var panel
    property alias strip: strip
    property alias media: media
    property alias grid: grid
    property alias apps: apps

    anchors.fill: parent

    HubSection {
        shown: part.panel.shown && strip.count > 0
        delay: 120
        y: part.panel.liveY
        height: strip.implicitHeight

        HubLive {
            id: strip

            anchors.fill: parent
            deck: part.panel.deck
            screenName: part.panel.screenName
            live: parent.visible
            focusIndex: part.panel.keys.indexIn("live")
        }
    }

    HubSection {
        shown: part.panel.shown && part.panel.hasMedia
        delay: 140
        y: part.panel.mediaY
        height: media.implicitHeight

        MediaCard {
            id: media

            anchors.fill: parent
            live: part.panel.shown
        }
        HubRing {
            shown: part.panel.keys.indexIn("media") === 0
            cornerRadius: 22
        }
    }

    HubSection {
        shown: part.panel.shown && grid.count > 0
        delay: 150
        y: part.panel.gridY
        height: grid.implicitHeight

        HubGrid {
            id: grid

            anchors.fill: parent
            deck: part.panel.deck
            screenName: part.panel.screenName
            live: parent.visible
            focusIndex: part.panel.keys.indexIn("glances")
            onMenuRequested: (def, button, open) => part.panel.appMenu.showGlance(def, button, open, grid.names.length > 1)
        }
    }

    HubSection {
        shown: part.panel.shown
        delay: 160
        y: part.panel.appsY
        height: apps.implicitHeight

        AppGrid {
            id: apps

            anchors.fill: parent
            screenName: part.panel.screenName
            focusIndex: part.panel.keys.indexIn("apps")
            onMenuRequested: (app, button) => part.panel.appMenu.showApp(app, button)
        }
    }

}
