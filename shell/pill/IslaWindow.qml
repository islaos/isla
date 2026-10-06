// One island per monitor: the layer window, the morphing body and every Activity in it.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.apps.files
import qs.apps.files.picker
import qs.apps.slack
import qs.apps.slack.calls.invite
import qs.apps.spotify
import qs.apps.whatsapp
import qs.launcher
import qs.notifications
import qs.osd
import qs.panel
import qs.services.state
import qs.share
import qs.ui

// One island per monitor. The layer surface is a fixed transparent canvas
// big enough for the largest state, so the compositor never resizes it while
// the pill morphs; the input mask follows the pill, so everything around it
// stays clickable.
//
// What the pill shows is decided by its activities (components/Activity):
// every Activity child of `body` is a state, and the wanted one with the
// highest priority is on screen. The pill springs to that activity's size
// and radius while the outgoing content dissolves and the incoming one
// settles. Adding a state is adding one Activity below.
PanelWindow {
    id: win

    required property ShellScreen modelData

    readonly property var monitor: Hyprland.monitorFor(modelData)
    // Full compact layout (workspaces, status, clock) on every monitor;
    // the minimal one (clock and media only) while IslaState.minimal is on.
    readonly property bool primary: !IslaState.minimal
    readonly property bool launcherHere: IslaState.launcherOpen && IslaState.launcherScreen === modelData.name
    property bool hoverOpen: false
    // Opened from the keyboard: stays until toggled again, the pointer
    // leaves it, or a few seconds pass without the pointer coming.
    readonly property bool peeking: IslaState.peekScreen === modelData.name

    readonly property Activity current: body.current as Activity
    readonly property string mode: current ? current.name : "compact"
    // Open: on screen is the hover panel or anything ranked above it (the
    // launcher, an app view, any view added later), not a banner. Then a
    // notification goes to the history only, so the island never changes
    // under the user (NotificationCenter.setBusy).
    readonly property bool busy: current !== null && current !== banner && current.priority >= expanded.priority
    // An app view or the launcher (anything ranked above the hover panel
    // that is not a banner). The pointer sits over it while it is open, so
    // hover must not arm the panel underneath: closing it goes back to the
    // resting pill, and the panel opens again only on a fresh hover.
    readonly property bool appOpen: current !== null && current !== banner && current.priority > expanded.priority

    readonly property int compactHeight: 32

    readonly property real targetWidth: current ? current.implicitWidth : 200
    readonly property real targetHeight: current ? current.implicitHeight : compactHeight
    readonly property real targetRadius: current ? current.radius : compactHeight / 2
    // Growing overshoots a little, like the island swelling open; tucking
    // back in is firmer so the resting pill never wobbles. The huddle
    // invite tucking into its ringing pill is a tuck too.
    readonly property bool growing: mode !== "compact" && mode !== "huddle-ring"

    screen: modelData
    anchors.top: true
    // Room for the largest state (Files, WhatsApp or Slack) and the shadow
    // under it.
    implicitWidth: Math.max(760, whatsapp.implicitWidth + 80, slack.implicitWidth + 80, files.implicitWidth + 80)
    // WhatsApp and Slack count their picker tray hanging under them.
    implicitHeight: Math.max(520, whatsapp.implicitHeight + pick.gap + pick.trayHeight + 48, slack.implicitHeight + pick.gap + pick.trayHeight + 48, files.implicitHeight + 48)
    color: "transparent"
    // Floats over windows like Apple's island unless the user asked
    // (toggleReserve) for a strip of its own.
    exclusiveZone: IslaState.reserve ? compactHeight : 0
    // The pill, and the picker's neck and body while they are out.
    mask: Region {
        item: shape

        Region {
            item: pick.visible ? pick.neckItem : null
        }
        Region {
            item: pick.visible ? pick.bodyItem : null
        }
    }

    WlrLayershell.namespace: "isla"
    WlrLayershell.layer: WlrLayer.Top
    // While a keyboard activity (the launcher) is open the keyboard belongs
    // to it: the focus grab below hands this surface the keyboard and keeps
    // it there. Exclusive layer focus is not used on purpose: Hyprland then
    // routes every click on the monitor to the exclusive layer, so a click
    // outside could never be told apart and the launcher could not close on
    // it.
    WlrLayershell.keyboardFocus: current && current.keyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    onLauncherHereChanged: hoverOpen = false
    onAppOpenChanged: {
        expand.stop();
        hoverOpen = false;
    }
    onBusyChanged: NotificationCenter.setBusy(modelData.name, busy)
    Component.onDestruction: NotificationCenter.setBusy(modelData.name, false)

    // A click anywhere outside the island ends the grab, which closes the
    // keyboard activity; Esc and launching close it from the inside.
    HyprlandFocusGrab {
        windows: [win]
        active: win.current !== null && win.current.keyboard
        onCleared: {
            if (win.current)
                win.current.dismissRequested();
        }
    }

    Spring {
        id: widthSpring

        target: win.targetWidth
        response: win.growing ? 0.44 : 0.38
        dampingFraction: win.growing ? 0.74 : 0.86
    }
    Spring {
        id: heightSpring

        target: win.targetHeight
        response: win.growing ? 0.5 : 0.4
        dampingFraction: win.growing ? 0.72 : 0.88
    }
    Spring {
        id: radiusSpring

        target: win.targetRadius
        response: 0.42
        dampingFraction: 0.9
    }

    RectangularShadow {
        x: shape.x + shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        radius: shape.clampedRadius
        blur: 28
        offset.y: 8
        color: "#000000"
        opacity: 0.55 * Math.max(0, Math.min(1, (heightSpring.value - win.compactHeight) / 40))
    }

    // The web apps' file picker (WhatsApp's or Slack's): a second body
    // budding under the pill while the page on screen waits for files
    // (its pickRequest). Part of this surface, so the focus grab and the
    // input mask cover it too; drawn before the pill so the neck tucks
    // under its edge.
    PickBud {
        id: pick

        // The web view on screen and its page, or null.
        readonly property Item host: whatsapp.shown ? whatsapp : slack.shown ? slack : null
        readonly property var page: host === whatsapp ? WhatsApp : host === slack ? Slack : null
        // The zoom of the web view on screen, or WhatsApp's while none is.
        readonly property real hostFactor: host === slack ? slack.factor : whatsapp.factor

        open: page !== null && page.pickRequest !== null
        x: shape.x + shape.shoulder + Math.round((shape.bodyWidth - width) / 2)
        y: shape.bodyHeight
        width: (host || whatsapp).implicitWidth
        trayHeight: Math.round(232 * hostFactor)
        tray.request: page ? page.pickRequest : null
        tray.multiple: page ? page.pickMultiple : true
        tray.factor: hostFactor
        tray.previewHost: host || whatsapp
    }

    Connections {
        target: pick.tray

        function onAnswered(paths) {
            if (pick.page)
                pick.page.answerPick(paths);
        }
    }

    IslaShape {
        id: shape

        // Centered, plus the huddle invite's arrival wobble.
        x: Math.round((win.width - width) / 2) + (huddleInvite.shown ? huddleInvite.wobble : 0)
        bodyWidth: widthSpring.value
        bodyHeight: heightSpring.value
        radius: radiusSpring.value

        // On the shape itself, so it stays hovered over every child,
        // buttons included.
        HoverHandler {
            id: shapeHover

            onHoveredChanged: {
                if (hovered) {
                    collapse.stop();
                    expand.start();
                } else {
                    expand.stop();
                    collapse.start();
                }
            }
        }

        // Background click: expands the resting island at once.
        MouseArea {
            anchors.fill: parent
            onClicked: if (win.mode === "compact") win.hoverOpen = true
        }

        ActivityStage {
            id: body

            x: shape.shoulder
            width: shape.bodyWidth
            height: shape.bodyHeight
            clip: true

            // The states, by priority: compact 0 (always wanted), track
            // peek 30, volume OSD 40, expanded 50, notification 90, huddle
            // invite 92, Spotify, WhatsApp, Slack and Files 95 (never open
            // together), launcher and screen share picker 100 (the picker
            // closes the launcher). A transient display ranks under the
            // hover panel so it never yanks the panel away from the pointer.

            CompactView {
                id: compactView

                monitor: win.monitor
                primary: win.primary
            }

            TrackPeekView {
                screenName: win.modelData.name
            }

            VolumeOsdView {
                screenName: win.modelData.name
            }

            LayoutOsdView {
                screenName: win.modelData.name
            }

            ExpandedView {
                id: expanded

                screenName: win.modelData.name
                hoverOpen: win.hoverOpen || win.peeking
            }

            NotificationView {
                id: banner

                screenName: win.modelData.name
            }

            // A Slack huddle invite while the Slack view is not on this
            // monitor (92: over banners, under the app views).
            HuddleInviteView {
                id: huddleInvite

                screenName: win.modelData.name
            }

            // The Spotify app, opened from IPC (toggleSpotify). It owns the
            // keyboard while open and sits above banners so typing a search
            // is never interrupted.
            Activity {
                name: "spotify"
                priority: 95
                wanted: IslaState.spotifyScreen === win.modelData.name
                keyboard: true
                implicitWidth: spotifyView.preferredWidth
                implicitHeight: spotifyView.preferredHeight
                radius: spotifyView.outerRadius
                onDismissRequested: IslaState.closeSpotify()

                SpotifyView {
                    id: spotifyView

                    anchors.fill: parent
                    shown: parent.shown
                    onClose: IslaState.closeSpotify()
                }

                // Dev only: the `spotifydev` IPC (apps/spotify/dev/ipc) while the
                // mock backend is on; nothing loads otherwise.
                Loader {
                    Component.onCompleted: {
                        if (Spotify.mock)
                            setSource("../apps/spotify/dev/ipc/SpotifyDevHook.qml", {
                                view: spotifyView,
                                hostName: win.modelData.name
                            });
                    }
                }
            }

            // WhatsApp Web, opened from IPC (toggleWhatsApp). Keyboard
            // activity like Spotify; the page stays loaded while hidden.
            WhatsAppView {
                id: whatsapp

                output: win.modelData
                picker: pick.tray
            }

            // Slack's web client, opened from IPC (toggleSlack, Super+A).
            // Keyboard activity like WhatsApp; the page stays loaded while
            // hidden.
            SlackView {
                id: slack

                output: win.modelData
                picker: pick.tray
            }

            // Isla Files, opened from IPC (toggleFiles, Super+E).
            FilesView {
                id: files

                output: win.modelData
            }

            LauncherView {
                wanted: win.launcherHere
            }

            // The screen share picker, asked through IPC (pickShare) by
            // isla-share-picker when an app starts a screen share.
            SharePickerView {
                screenName: win.modelData.name
            }
        }
    }

    // Off the huddle's segment or controls onto the rest of the pill: the
    // hover panel arms as on a fresh hover.
    Connections {
        target: compactView

        function onHoldsHoverChanged() {
            if (!compactView.holdsHover && shapeHover.hovered)
                expand.restart();
        }
    }
    Timer {
        id: expand

        interval: 110
        onTriggered: if (!win.appOpen && !compactView.holdsHover) win.hoverOpen = true
    }
    Timer {
        id: collapse

        interval: 320
        onTriggered: {
            win.hoverOpen = false;
            if (win.peeking)
                IslaState.peekScreen = "";
        }
    }
    Timer {
        interval: 4000
        running: win.peeking && !shapeHover.hovered
        onTriggered: IslaState.peekScreen = ""
    }
}
