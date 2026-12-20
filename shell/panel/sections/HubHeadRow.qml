// The hub header: the time and weather at the left, the status buttons at the right.
import QtQuick
import qs.panel
import qs.notifications
import qs.panel.hub
import qs.pill
import qs.services.island
import qs.services.system
import qs.ui

// Laid over the whole panel; `panel` is the hub that owns the state, the keys and the menus.
Item {
    id: part

    required property var panel
    property alias buttons: buttons

    anchors.fill: parent

    Reveal {
        shown: part.panel.shown
        delay: 70
        x: part.panel.pad + 4
        y: part.panel.pad
        width: part.panel.width - 2 * part.panel.pad - 4
        height: 50
        transformOrigin: Item.Left

        PanelHeader {
            anchors.verticalCenter: parent.verticalCenter
            statusHovered: buttons.hovered
            statusCaption: buttons.caption
        }
    }

    Reveal {
        shown: part.panel.shown
        delay: 110
        anchors.right: parent.right
        anchors.rightMargin: part.panel.pad
        y: part.panel.pad + 5
        width: buttons.implicitWidth
        height: 40
        transformOrigin: Item.Right

        StatusButtons {
            id: buttons

            focusIndex: part.panel.keys.indexIn("status")
            onPageRequested: page => part.panel.deck.hub.run(() => ControlCenter.open(part.panel.deck, page))
        }
    }

}
