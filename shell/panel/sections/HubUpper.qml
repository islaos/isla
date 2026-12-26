// The hub's upper sections: what is live, pinned, and the widget grid under it.
import QtQuick
import qs.panel.home.grid
import qs.panel.hub.live

// Laid over the whole panel; `panel` is the hub that owns the state, the keys and the menus.
Item {
    id: part

    required property var panel
    property alias strip: strip
    property alias grid: grid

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
        id: section

        shown: part.panel.shown && grid.count > 0
        delay: 140
        x: 0
        width: parent.width
        y: part.panel.gridY - 8
        height: part.panel.gridHeight + 16

        HomeGrid {
            id: grid

            readonly property int at: part.panel.keys.indexIn("widgets")

            anchors.fill: parent
            deck: part.panel.deck
            screenName: part.panel.screenName
            menu: part.panel.appMenu
            edit: part.panel.edit
            foldY: part.panel.cap - part.panel.gridY - part.panel.gap - 40 - 14
            live: section.visible
            focused: at >= 0 && at < ordered.length ? ordered[at].id : ""

            Binding {
                target: grid.apps
                property: "focusIndex"
                value: part.panel.keys.indexIn("apps")
                when: grid.apps !== null
            }
            Binding {
                target: grid.history
                property: "focusIndex"
                value: part.panel.keys.indexIn("notifications")
                when: grid.history !== null
            }
        }
    }
}
