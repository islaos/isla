import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services

// Hover presentation. The time grows where the compact clock sat in
// spirit, the status trio becomes buttons into Noctalia's control center,
// and tray apps live in an inset tray concentric with the pill.
Item {
    id: expanded

    property bool shown: false
    // True while a tray menu is open, so the island stays expanded under it.
    readonly property bool holding: trayMenu.visible

    readonly property int pad: 16
    readonly property int outerRadius: 34

    implicitWidth: 420
    implicitHeight: pad + 50 + 12 + 40 + 12

    Reveal {
        id: header

        shown: expanded.shown
        delay: 70
        x: expanded.pad + 4
        y: expanded.pad
        width: expanded.width - 2 * expanded.pad - 4
        height: 50
        transformOrigin: Item.Left

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                text: Clock.time
                font.family: Theme.font
                font.pixelSize: 30
                font.weight: Font.Bold
                font.letterSpacing: -0.5
                color: Theme.ink
                renderType: Text.NativeRendering
            }

            // Doubles as the caption for whichever status button is hovered.
            Text {
                width: 220
                elide: Text.ElideRight
                text: network.hovered ? SystemStatus.networkLabel
                    : volume.hovered ? "Volume " + SystemStatus.volumeLabel
                    : bluetooth.hovered ? SystemStatus.bluetoothLabel
                    : Clock.date
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 110
        anchors.right: parent.right
        anchors.rightMargin: expanded.pad
        y: expanded.pad + 5
        width: buttons.implicitWidth
        height: 40
        transformOrigin: Item.Right

        Row {
            id: buttons

            spacing: 8

            CircleButton {
                id: network

                label: "Network: " + SystemStatus.networkLabel
                glyph: SystemStatus.networkGlyph
                on: SystemStatus.online
                onClicked: IslandState.noctalia(["panel-toggle", "control-center", "network"])
            }
            CircleButton {
                id: volume

                label: "Volume " + SystemStatus.volumeLabel
                glyph: SystemStatus.volumeGlyph
                level: SystemStatus.audioReady && !SystemStatus.muted ? SystemStatus.volume : -1
                onClicked: IslandState.noctalia(["panel-toggle", "control-center", "audio"])
            }
            CircleButton {
                id: bluetooth

                label: SystemStatus.bluetoothLabel
                glyph: SystemStatus.bluetoothGlyph
                on: SystemStatus.bluetoothDevice !== null
                onClicked: IslandState.noctalia(["panel-toggle", "control-center", "bluetooth"])
            }
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 150
        x: 12
        y: expanded.pad + 50 + 12
        width: expanded.width - 24
        height: 40
        fromScale: 0.97

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.fill
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: SystemStatus.trayItems

                delegate: Item {
                    id: trayItem

                    required property var modelData

                    width: 30
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.fillHover
                        opacity: trayMouse.containsMouse ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                            }
                        }
                    }

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 18
                        source: trayItem.modelData.icon
                        asynchronous: true
                    }

                    MouseArea {
                        id: trayMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: event => {
                            const item = trayItem.modelData;
                            if (event.button === Qt.MiddleButton) {
                                item.secondaryActivate();
                            } else if ((event.button === Qt.RightButton || item.onlyMenu) && item.hasMenu) {
                                trayMenu.anchor.item = trayItem;
                                trayMenu.menu = item.menu;
                                trayMenu.open();
                            } else {
                                item.activate();
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            visible: SystemStatus.trayItems.length === 0
            text: "No tray apps running"
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            CircleButton {
                diameter: 30
                quiet: true
                label: "Settings"
                glyph: Theme.glyph.settings
                onClicked: IslandState.noctalia(["settings-toggle"])
            }
            CircleButton {
                diameter: 30
                quiet: true
                label: "Power"
                glyph: Theme.glyph.power
                onClicked: IslandState.noctalia(["panel-toggle", "session"])
            }
        }
    }

    QsMenuAnchor {
        id: trayMenu

        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
    }
}
