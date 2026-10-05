import QtQuick
import Quickshell
import qs.components
import qs.services

// Slack inside the island, opened from IPC (toggleSlack, Super+A). Larger
// than the WhatsApp view, since it is a work tool read for long stretches:
// 1180x780 on a 1440p monitor, scaled with the monitor's logical height.
// The page zoom is that scale times IslaState.slackZoom (Ctrl+= / Ctrl+- /
// Ctrl+0 in the view), clamped so Slack keeps its full desktop layout.
//
// The page belongs to the Slack singleton: showing this activity moves it
// into this monitor's frame; hidden, it keeps running (and notifying). Esc
// stays with Slack (it closes threads, menus and dialogs); Super+A or a
// click outside the island closes the view.
Activity {
    id: view

    required property ShellScreen output

    readonly property int baseWidth: 1180
    readonly property int baseHeight: 780
    readonly property int minWidth: 860
    readonly property real factor: Math.max(minWidth / baseWidth, output.height / 1440)
    // Slack falls back to a narrow layout below about 1000 CSS pixels, so
    // the zoom never makes the page narrower than that.
    readonly property real zoom: Math.min(factor * IslaState.slackZoom, (width - 2 * inset) / 1000)
    readonly property int inset: 10

    name: "slack"
    priority: 95
    // Tucked away while the desktop's file dialog is up (see WhatsAppView).
    keyboard: true
    radius: 28
    wanted: IslaState.slackScreen === output.name && Slack.pendingFile === null
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: {
        Slack.answerPick(null);
        IslaState.closeSlack();
    }

    // The picker body under the pill (IslaWindow sets it).
    property Item picker: null
    readonly property bool picking: shown && Slack.pickRequest !== null
    onPickingChanged: {
        if (picking && picker)
            picker.forceActiveFocus();
        else if (shown && Slack.view !== null)
            Slack.view.forceActiveFocus();
    }

    onShownChanged: {
        if (shown)
            Slack.attach(frame).forceActiveFocus();
        else
            Slack.answerPick(null);
    }

    // Running in the background (opened before, not quit): the primary
    // monitor's hidden frame loads the page at startup.
    readonly property bool preload: IslaState.slackRunning && Slack.sourcesLoaded && output.name === IslaState.primaryScreen
    onPreloadChanged: if (preload && Slack.view === null) Slack.attach(frame)
    Component.onCompleted: if (preload && Slack.view === null) Slack.attach(frame)

    Reveal {
        id: frame

        readonly property real webZoom: view.zoom

        shown: view.shown
        delay: 60
        inDuration: 340
        fromScale: 0.97
        transformOrigin: Item.Top
        x: view.inset
        y: 4
        width: parent.width - 2 * view.inset
        height: parent.height - y - view.inset

        Rectangle {
            anchors.fill: parent
            visible: Slack.failed
            color: Theme.pill
            z: 1

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 64, 360)
                spacing: 10

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Slack didn\u2019t load"
                    font.family: Theme.font
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: "Check the internet connection, then try again."
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
                Item {
                    width: parent.width
                    height: 34 + 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: retryLabel.implicitWidth + 32
                        height: 34
                        radius: height / 2
                        color: Theme.accent
                        scale: retryMouse.pressed ? 0.96 : 1
                        border.width: retryMouse.activeFocus ? 2 : 0
                        border.color: Theme.ink
                        Accessible.role: Accessible.Button
                        Accessible.name: retryLabel.text

                        Text {
                            id: retryLabel

                            anchors.centerIn: parent
                            text: "Try again"
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.onAccent
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: retryMouse

                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            activeFocusOnTab: true
                            onClicked: Slack.reload()
                            Keys.onReturnPressed: Slack.reload()
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 140
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }
}
