// The app's frame: the toolbar, the body 8 px under it (main column and right pane, 12 apart) and the status line at the foot.
import QtQuick
import qs.apps.calendar.view.toolbar
import qs.ui

Reveal {
    id: frame

    required property var view
    required property var keys
    readonly property alias main: main
    readonly property alias pane: pane

    signal connectWanted
    signal fixWanted(var account)

    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    Toolbar {
        id: toolbar

        width: parent.width
        view: frame.view
        keys: frame.keys
    }

    Item {
        id: body

        anchors.top: toolbar.bottom
        anchors.topMargin: 8
        anchors.bottom: status.top
        width: parent.width

        MainColumn {
            id: main

            width: body.width - pane.width - (pane.floating ? 0 : 12)
            height: parent.height
            view: frame.view
            onConnectWanted: frame.connectWanted()
        }

        SidePane {
            id: pane

            x: body.width - width
            height: parent.height
            view: frame.view
        }
    }

    StatusLine {
        id: status

        anchors.bottom: parent.bottom
        width: parent.width
        selected: !!frame.view.selected
        onFixWanted: account => frame.fixWanted(account)
    }
}
