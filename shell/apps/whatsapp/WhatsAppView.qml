// WhatsApp activity: the island grows into a window hosting the shared WhatsApp Web page.
import QtQuick
import Quickshell
import qs.pill
import qs.services.state
import qs.ui

// WhatsApp inside the island, opened from IPC (toggleWhatsApp). The pill
// grows into a 900x620 screen on a 1440p monitor, scaled with the monitor's
// logical height but never narrower than WhatsApp's two-pane layout. The
// page is zoomed by the same factor, so it lays out identically everywhere.
//
// The page itself belongs to the WhatsApp singleton: showing this activity
// moves it into this monitor's frame. Hidden, the frame is invisible and
// disabled, so the page keeps running (and notifying) without drawing or
// taking input. Esc stays with WhatsApp (it closes chats and panels);
// Super+W or a click outside the island closes the view.
Activity {
    id: view

    required property ShellScreen output

    readonly property int baseWidth: 900
    readonly property int baseHeight: 620
    readonly property int minWidth: 760
    readonly property real factor: Math.max(minWidth / baseWidth, output.height / 1440)
    // Keeps the page's square corners inside the rounded bottom corners
    // (an inset of at least radius * (1 - 1/sqrt 2)).
    readonly property int inset: 10

    name: "whatsapp"
    priority: 95
    // While the desktop's file dialog is up (folder uploads, or no
    // isla-files) the panel tucks back into the pill: that dialog is a
    // normal window, under the island's layer, so the open panel would
    // cover it and a click in it would count as outside. Answering it
    // brings the same page back. The island's own picker hangs under the
    // panel instead, so the panel stays.
    keyboard: true
    radius: 28
    wanted: IslaState.whatsappScreen === output.name && WhatsApp.pendingFile === null
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    // A click outside the island also cancels the picker.
    onDismissRequested: {
        WhatsApp.answerPick(null);
        IslaState.closeWhatsApp();
    }

    // The picker body under the pill (IslaWindow sets it): it has the
    // keyboard while it is up, and the page gets it back after.
    property Item picker: null
    readonly property bool picking: shown && WhatsApp.pickRequest !== null
    onPickingChanged: {
        if (picking && picker)
            picker.forceActiveFocus();
        else if (shown && WhatsApp.view !== null)
            WhatsApp.view.forceActiveFocus();
    }

    onShownChanged: {
        if (shown)
            WhatsApp.attach(frame).forceActiveFocus();
        else
            // Hidden (Super+W, another view) with the picker up: the page
            // gets its cancel instead of waiting unseen.
            WhatsApp.answerPick(null);
    }

    // Running in the background (opened before, not quit): the primary
    // monitor's hidden frame loads the page at startup, so notifications
    // arrive before the first Super+W. It waits for isla.css and isla.js,
    // or the page would load without them.
    readonly property bool preload: IslaState.whatsappRunning && WhatsApp.sourcesLoaded && output.name === IslaState.primaryScreen
    onPreloadChanged: if (preload && WhatsApp.view === null) WhatsApp.attach(frame)
    Component.onCompleted: if (preload && WhatsApp.view === null) WhatsApp.attach(frame)

    Reveal {
        id: frame

        readonly property real webZoom: view.factor

        shown: view.shown
        delay: 60
        inDuration: 340
        fromScale: 0.97
        transformOrigin: Item.Top
        x: view.inset
        y: 4
        width: parent.width - 2 * view.inset
        height: parent.height - y - view.inset

        // The page failed to load (offline, DNS): say so and offer a retry
        // instead of Chromium's error page.
        Rectangle {
            anchors.fill: parent
            visible: WhatsApp.failed
            color: Theme.pill
            z: 1

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 64, 360)
                spacing: 10

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "WhatsApp didn\u2019t load"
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
                        id: retry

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
                            onClicked: WhatsApp.reload()
                            Keys.onReturnPressed: WhatsApp.reload()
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
