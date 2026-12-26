pragma ComponentBehavior: Bound

// The hub's edit mode and overlays: its state, its keys (taken before the hub's own), the gallery and the pop-up menu.
import QtQuick
import qs.panel.home.edit
import qs.panel.home.gallery
import qs.panel.hub.menu

Item {
    id: part

    required property var panel
    readonly property HomeEdit edit: HomeEdit {
        screenName: part.panel.screenName
        onEditingChanged: if (editing)
            part.panel.menuItem = null
    }

    readonly property alias menu: appMenu

    anchors.fill: parent

    Component.onCompleted: panel.keys.Keys.forwardTo = [taker]

    EditKeys {
        id: editKeys

        edit: part.edit
        grid: part.panel.grid
        bar: part.panel.editBar
        gallery: loader.item
    }

    Item {
        id: taker

        Keys.onPressed: event => event.accepted = editKeys.handle(event)
    }

    Loader {
        id: loader

        anchors.fill: parent
        active: part.edit.gallery

        sourceComponent: Gallery {
            edit: part.edit
            screenName: part.panel.screenName
        }
    }

    // The apps', the widgets' and the tray's menu, over the whole panel.
    HubMenu {
        id: appMenu

        screenName: part.panel.screenName

        onClosed: part.panel.refocus()
    }
}
