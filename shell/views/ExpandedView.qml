import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services

// Hover presentation. The time grows where the compact clock sat in
// spirit, with the weather beside it; the status trio becomes buttons into
// Noctalia's control center. Below, inset sections concentric with the pill
// stack up: what is playing, the island's own apps, the tray apps, and
// recent notifications.
Activity {
    id: expanded

    // Hover asks for the panel; the window owns that state.
    property bool hoverOpen: false
    // Output this island is on: the app buttons open their view here.
    property string screenName

    readonly property int pad: 16
    readonly property int gap: 12
    readonly property bool hasMedia: Media.active

    readonly property real mediaY: pad + 50 + gap
    readonly property real appsY: mediaY + (hasMedia ? media.implicitHeight + gap : 0)
    readonly property real trayY: appsY + 40 + gap
    readonly property real historyY: trayY + 40 + gap

    // The tray item whose menu the panel shows in place of the history,
    // drawn by the island (TrayMenu) instead of the app's toolkit.
    property var menuItem: null

    function showMenu(item) {
        menuItem = item;
        trayMenu.forceActiveFocus();
    }

    function toggleMenu(item) {
        if (menuItem === item)
            menuItem = null;
        else
            showMenu(item);
    }

    name: "expanded"
    priority: 50
    // An open tray menu keeps the panel up, and like the launcher holds the
    // keyboard (Esc) and closes on a click outside the island.
    wanted: hoverOpen || menuItem !== null
    keyboard: menuItem !== null
    onDismissRequested: menuItem = null
    radius: 34
    implicitWidth: 420
    implicitHeight: historyY + (menuItem !== null ? trayMenu.implicitHeight : history.implicitHeight) + gap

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

            Row {
                spacing: 12

                Text {
                    id: time

                    text: Clock.time
                    font.family: Theme.font
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    font.letterSpacing: -0.5
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }

                Row {
                    // A Row's own baseline is its top; lend it the
                    // temperature's so it sits on the clock's baseline.
                    baselineOffset: temperature.y + temperature.baselineOffset
                    anchors.baseline: time.baseline
                    visible: Weather.ready
                    spacing: 5

                    Glyph {
                        anchors.baseline: temperature.baseline
                        size: 17
                        color: Theme.inkDim
                        text: Weather.glyph
                    }
                    Text {
                        id: temperature

                        text: Weather.temperatureLabel
                        font.family: Theme.font
                        font.pixelSize: 17
                        font.features: { "tnum": 1 }
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }

                    HoverHandler {
                        id: weatherHover
                    }
                }
            }

            // Doubles as the caption for whichever status button is hovered.
            Text {
                width: 220
                elide: Text.ElideRight
                text: network.hovered ? SystemStatus.networkLabel
                    : volume.hovered ? "Volume " + SystemStatus.volumeLabel
                    : bluetooth.hovered ? SystemStatus.bluetoothLabel
                    : weatherHover.hovered && Weather.ready ? Weather.condition + (Weather.place ? " in " + Weather.place : "")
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
                onClicked: IslaState.noctalia(["panel-toggle", "control-center", "network"])
            }
            CircleButton {
                id: volume

                label: "Volume " + SystemStatus.volumeLabel
                glyph: SystemStatus.volumeGlyph
                level: SystemStatus.audioReady && !SystemStatus.muted ? SystemStatus.volume : -1
                onClicked: IslaState.noctalia(["panel-toggle", "control-center", "audio"])

                VolumeWheel {}
            }
            CircleButton {
                id: bluetooth

                label: SystemStatus.bluetoothLabel
                glyph: SystemStatus.bluetoothGlyph
                on: SystemStatus.bluetoothDevice !== null
                onClicked: IslaState.noctalia(["panel-toggle", "control-center", "bluetooth"])
            }
        }
    }

    Reveal {
        shown: expanded.shown && expanded.hasMedia
        delay: 140
        x: 12
        y: expanded.mediaY
        width: expanded.width - 24
        height: media.implicitHeight
        fromScale: 0.97

        MediaCard {
            id: media

            anchors.fill: parent
            live: expanded.shown
        }
    }

    // One pill per island app (IslaState.apps), sharing the row. Hovering
    // one lifts its name to show the keybind under it, so the shortcut is
    // learned on the way rather than needed.
    Reveal {
        shown: expanded.shown
        delay: 155
        x: 12
        y: expanded.appsY
        width: expanded.width - 24
        height: 40
        fromScale: 0.97

        Row {
            id: apps

            readonly property real buttonWidth: (width - spacing * (IslaState.apps.length - 1)) / IslaState.apps.length

            anchors.fill: parent
            spacing: 8

            Repeater {
                model: IslaState.apps

                delegate: Item {
                    id: app

                    required property var modelData
                    readonly property bool hovered: appMouse.containsMouse

                    width: apps.buttonWidth
                    height: apps.height

                    Accessible.role: Accessible.Button
                    Accessible.name: "Open " + modelData.name + (modelData.unread > 0 ? ", " + modelData.unread + " unread" : "") + (modelData.shortcut ? " (" + modelData.shortcut + ")" : "")

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: app.hovered ? Theme.fillHover : Theme.fill
                        scale: appMouse.pressed ? 0.96 : 1

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }
                        }
                        Behavior on scale {
                            NumberAnimation {
                                duration: 160
                                easing.type: Easing.OutBack
                            }
                        }
                    }

                    Item {
                        anchors.centerIn: parent
                        width: mark.width + 9 + label.width
                        height: parent.height

                        Item {
                            id: mark

                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22

                            IconImage {
                                anchors.fill: parent
                                visible: app.modelData.iconSource !== ""
                                source: app.modelData.iconSource
                                asynchronous: true
                            }
                            Glyph {
                                anchors.centerIn: parent
                                visible: app.modelData.iconSource === ""
                                size: 18
                                text: app.modelData.glyph
                            }

                            // Something waiting in the app.
                            Rectangle {
                                x: parent.width - 6
                                y: -2
                                width: 9
                                height: 9
                                radius: 4.5
                                color: Theme.accent
                                border.width: 1.5
                                border.color: "#000000"
                                visible: app.modelData.unread > 0
                            }
                        }

                        Item {
                            id: label

                            x: mark.width + 9
                            width: Math.max(name.implicitWidth, hint.implicitWidth)
                            height: parent.height

                            Text {
                                id: name

                                y: Math.round((parent.height - height) / 2 - (app.hovered && hint.text !== "" ? 7 : 0))
                                text: app.modelData.name
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.ink
                                renderType: Text.NativeRendering

                                Behavior on y {
                                    NumberAnimation {
                                        duration: 160
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            Text {
                                id: hint

                                y: name.y + name.height - 1
                                text: app.modelData.shortcut
                                opacity: app.hovered ? 1 : 0
                                font.family: Theme.font
                                font.pixelSize: 11
                                color: Theme.inkDim
                                renderType: Text.NativeRendering

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 140
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: appMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: app.modelData.openRequested(expanded.screenName)
                    }
                }
            }
        }
    }

    Reveal {
        shown: expanded.shown
        delay: 170
        x: 12
        y: expanded.trayY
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

                    // A left click on an app without a window to raise
                    // falls back to its menu.
                    function openMenu() {
                        expanded.showMenu(modelData);
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.fillHover
                        opacity: trayMouse.containsMouse || expanded.menuItem === trayItem.modelData ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation {
                                duration: 120
                            }
                        }
                    }

                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 18
                        source: AppIcons.tray(trayItem.modelData)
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
                            if (event.button === Qt.MiddleButton)
                                item.secondaryActivate();
                            else if (event.button === Qt.RightButton && item.hasMenu)
                                expanded.toggleMenu(item);
                            else if (event.button === Qt.LeftButton)
                                Windows.activateTrayItem(item, () => trayItem.openMenu());
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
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
                quiet: !IslaState.minimal
                on: IslaState.minimal
                label: IslaState.minimal ? "Show full pill (Super+I)" : "Minimal pill (Super+I)"
                // nf-md-arrow_collapse_horizontal / arrow_expand_horizontal
                glyph: IslaState.minimal ? String.fromCodePoint(0xF084E) : String.fromCodePoint(0xF084C)
                onClicked: IslaState.toggleMinimal()
            }
            CircleButton {
                diameter: 30
                quiet: true
                label: "Settings"
                glyph: Theme.glyph.settings
                onClicked: IslaState.noctalia(["settings-toggle"])
            }
            CircleButton {
                diameter: 30
                quiet: true
                label: "Power"
                glyph: Theme.glyph.power
                onClicked: IslaState.noctalia(["panel-toggle", "session"])
            }
        }
    }

    Reveal {
        shown: expanded.shown && expanded.menuItem === null
        delay: 200
        x: 12
        y: expanded.historyY
        width: expanded.width - 24
        height: history.implicitHeight
        fromScale: 0.97

        NotificationHistory {
            id: history

            anchors.fill: parent
            hold: expanded.shown
        }
    }

    Reveal {
        shown: expanded.shown && expanded.menuItem !== null
        delay: 40
        x: 12
        y: expanded.historyY
        width: expanded.width - 24
        height: trayMenu.implicitHeight
        fromScale: 0.97
        transformOrigin: Item.Top

        TrayMenu {
            id: trayMenu

            anchors.fill: parent
            item: expanded.menuItem
            focus: true
            onClosed: expanded.menuItem = null
            Keys.onEscapePressed: back()
        }
    }
}
