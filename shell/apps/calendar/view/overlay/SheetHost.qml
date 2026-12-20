pragma ComponentBehavior: Bound

// Sheets: Desk style over a dim layer; a click on the dim closes the sheet.
import QtQuick
import qs.apps.calendar.accounts.sheet
import qs.apps.calendar.compose
import qs.services.state

// Fills the view, so the dim layer covers it.
Item {
    id: host

    required property var view

    Rectangle {
        id: scrim

        anchors.fill: parent
        radius: 28
        color: Theme.scrim
        visible: sheet.item !== null

        MouseArea {
            anchors.fill: parent
            onClicked: host.view.closeSheet()
        }

        Loader {
            id: sheet

            readonly property Item content: item as Item

            anchors.centerIn: parent
            width: content ? content.implicitWidth : 0
            height: content ? Math.min(content.implicitHeight, host.height - 40) : 0
            sourceComponent: ({
                    "delete": deleteSheet,
                    scope: scopeSheet,
                    notify: scopeSheet,
                    disconnect: disconnectSheet
                })[host.view.sheet] || null
            transformOrigin: Item.Top
            onLoaded: {
                content.forceActiveFocus();
                if (!Theme.reducedMotion)
                    sheetIn.restart();
            }

            // The dialog grows from 0.96 at its top centre as the scrim fades in.
            ParallelAnimation {
                id: sheetIn

                NumberAnimation {
                    target: sheet
                    property: "scale"
                    from: 0.96
                    to: 1
                    duration: 200
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: scrim
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Component {
        id: deleteSheet

        DeleteSheet {
            view: host.view
        }
    }
    Component {
        id: scopeSheet

        RecurringScopeSheet {
            view: host.view
        }
    }
    Component {
        id: disconnectSheet

        DisconnectSheet {
            view: host.view
        }
    }
}
