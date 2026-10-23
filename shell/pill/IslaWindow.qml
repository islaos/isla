// One island per monitor: the layer window, the morphing body and every Activity in it.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.apps.calendar
import qs.apps.files
import qs.apps.files.picker
import qs.apps.slack
import qs.apps.spotify
import qs.apps.whatsapp
import qs.glances.meeting
import qs.launcher
import qs.notifications
import qs.notifications.screen
import qs.osd
import qs.panel
import qs.pill.deck
import qs.pill.edit
import qs.pill.glances
import qs.services.state
import qs.settings
import qs.share
import qs.ui

// One island per monitor. The layer surface is a fixed transparent canvas
// big enough for the largest state, so the compositor never resizes it while
// the pill morphs; the input mask follows the pill, so everything around it
// stays clickable.
//
// What the pill shows is decided by its activities (components/Activity):
// every Activity child of `body` is a state, and the wanted one with the
// highest priority is on screen. At rest that is the glance pager, driven
// by this monitor's Deck (pill/deck: the carousel, the open view, the rest
// return); the pill springs to any other activity's size and radius while
// the outgoing content dissolves and the incoming one settles.
PanelWindow {
    id: win

    required property ShellScreen modelData

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool launcherHere: IslaState.launcherOpen && IslaState.launcherScreen === modelData.name

    readonly property Activity current: body.current as Activity
    readonly property string mode: current ? current.name : "glances"
    // An app view or the launcher: anything ranked above the panel that is
    // not the notification banner.
    readonly property bool appOpen: current !== null && current !== banner && current.priority > expanded.priority

    readonly property int compactHeight: 32

    // This monitor's state machine (gestures SPEC 2).
    Deck {
        id: deck

        screenName: win.modelData.name
        monitor: win.monitor
        shape: shape
        appOpen: win.appOpen
        onJumpStarting: target => motion.prepareJump(pager.shapeAt(target))
    }

    PillMotion {
        id: motion

        current: win.current
        pager: pager
        deck: deck
        restHeight: win.compactHeight
    }

    // A log line on whether this island animates at its monitor's rate.
    FrameRateCheck {
        screenName: win.modelData.name
    }

    // The panel takes the keys itself (its hub navigation).
    onCurrentChanged: {
        if (current === cardView)
            keys.forceActiveFocus();
    }

    screen: modelData
    anchors.top: true
    // Room for the largest state (Files, WhatsApp or Slack), the shadow
    // under it and an ear on each side (up to 212 px plus its 8 px gap, at
    // the notifications' size), at the interface size, within the monitor.
    // The views lay out in 100% pixels inside `stage`.
    implicitWidth: Math.min(modelData.width, Math.ceil(Theme.ui * Math.max(760, Math.max(whatsapp.implicitWidth, slack.implicitWidth, files.implicitWidth) + 2 * Math.ceil(224 * Theme.notice))))
    // WhatsApp and Slack count their picker tray hanging under them.
    implicitHeight: Math.min(modelData.height, Math.ceil(Theme.ui * Math.max(520, whatsapp.implicitHeight + pick.gap + pick.trayHeight + 48, slack.implicitHeight + pick.gap + pick.trayHeight + 48, files.implicitHeight + 48)))
    color: "transparent"
    // Floats over windows like Apple's island unless the user asked
    // (toggleReserve) for a strip of its own.
    exclusiveZone: IslaState.reserve ? Math.ceil(compactHeight * Theme.ui) : 0
    mask: IslandMask {
        pill: shape
        pick: pick
        around: around
        keep: keepOpen
    }

    WlrLayershell.namespace: "isla"
    WlrLayershell.layer: WlrLayer.Top
    // While a keyboard activity (the launcher) is open the keyboard belongs
    // to it: the focus grab below hands this surface the keyboard and keeps
    // it there. Exclusive layer focus is not used on purpose: Hyprland then
    // routes every click on the monitor to the exclusive layer, so a click
    // outside could never be told apart and the launcher could not close on
    // it.
    // The deck's own layers (the menu card, an open bubble card, edit
    // mode) take the keyboard the same way.
    readonly property bool wantsKeyboard: (current !== null && current.keyboard) || deck.wantsKeyboard
    // At rest for a whole turn (not the launcher replacing a kept app): the
    // next open is a normal one, with no reopen step.
    onWantsKeyboardChanged: if (!wantsKeyboard)
        Qt.callLater(() => {
            if (!win.wantsKeyboard)
                keepOpen.rested = false;
        })
    WlrLayershell.keyboardFocus: keepOpen.reopening ? WlrKeyboardFocus.None : wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // A click anywhere outside the island ends the grab, which closes the
    // deck's layer on top, else the keyboard activity; Esc and launching
    // close it from the inside. An app kept open (KeepOpen) drops the grab:
    // a click outside reaches the window behind and leaves the app up, and
    // a click back on the island (focus on demand) gives it the keys again.
    // A deck layer over a kept app still takes the grab, so an outside click
    // closes that layer and the app stays.
    readonly property bool keptOpen: current !== null && current.keptOpen
    readonly property bool grabWanted: wantsKeyboard && (!keptOpen || deck.wantsKeyboard)
    HyprlandFocusGrab {
        windows: [win]
        active: win.grabWanted && !keepOpen.reopening
        onCleared: {
            if (deck.dismissLayer())
                return;
            if (win.current)
                win.current.dismissRequested();
        }
    }

    // Everything the island draws, at the interface size: laid out in 100%
    // pixels and scaled as one, so the pill's shape, springs and input
    // mask (Region maps through it) stay proportional and live.
    Item {
        id: stage

        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        IslandShadow {
            shape: shape
        }

        // A meeting's start: the island breathes an accent ring and glow.
        MeetingBreath {
            deck: deck
            shape: shape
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

        // Bubbles, ears and the quick actions card, drawn under the pill so
        // their necks tuck under its edge.
        IslandAround {
            id: around

            anchors.fill: parent
            deck: deck
            shape: shape
        }

        // Keep open, hung left of an open app.
        KeepOpen {
            id: keepOpen

            activity: win.current
            shape: shape
            grabWanted: win.grabWanted
        }

        IslaShape {
            id: shape

            x: Math.round((stage.width - width) / 2)
            bodyWidth: motion.width
            bodyHeight: motion.height
            radius: motion.radius
            openness: Math.max(0, Math.min(1, (motion.height - win.compactHeight) / 40))

            // On the shape itself, so it stays hovered over every child,
            // buttons included. Hover holds the idle timer (and, with the
            // hover setting on "expand", wakes Home).
            HoverHandler {
                id: shapeHover

                onHoveredChanged: deck.pillHovered = hovered
            }

            ActivityStage {
                id: body

                x: shape.shoulder
                width: shape.bodyWidth
                height: shape.bodyHeight
                clip: true

                // The states, by priority: the glance pager 0 (always
                // wanted), volume OSD 40, the panel and glance cards 50,
                // notification banner 90, Spotify, WhatsApp, Slack, Files and
                // Calendar
                // 95 (never open together), launcher and screen share picker
                // 100 (the picker closes the launcher).

                GlancePager {
                    id: pager

                    deck: deck
                    screenName: win.modelData.name
                }

                VolumeOsdView {
                    screenName: win.modelData.name
                }

                LayoutOsdView {
                    screenName: win.modelData.name
                }

                DemoOsdView {
                    screenName: win.modelData.name
                }

                ExpandedView {
                    id: expanded

                    screenName: win.modelData.name
                    deck: deck
                }

                GlanceCardView {
                    id: cardView

                    deck: deck
                    screenName: win.modelData.name
                }

                // Edit mode's chips row (48) while the deck edits.
                GlanceEditor {
                    deck: deck
                }

                NotificationsView {
                    deck: deck
                    screenName: win.modelData.name
                }

                SettingsView {
                    deck: deck
                    screenName: win.modelData.name
                }

                NotificationView {
                    id: banner

                    deck: deck
                    screenName: win.modelData.name
                }

                SpotifyActivity {
                    screenName: win.modelData.name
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

                // Isla's calendar, opened from IPC (openCalendar, Super+Alt+C)
                // and the Calendar glance.
                CalendarView {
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

        // Takes Esc while a glance card or a deck layer (menu, bubble card,
        // edit) holds the keyboard: the top one closes.
        Item {
            id: keys

            focus: true
            Keys.onEscapePressed: deck.pressEscape()
        }

        // Screen reader (gestures SPEC 7): a focusable group over the pill
        // with the deck's polite live region.
        DeckVoice {
            deck: deck
            x: shape.x + shape.shoulder
            width: shape.bodyWidth
            height: shape.bodyHeight
            radius: shape.radius
        }
    }

    DeckFocus {
        deck: deck
        keys: keys
        current: win.current
    }

    // The IPC's toggleKeepOpen: false when nothing on screen can be kept open.
    function toggleKeepOpen(): bool {
        return keepOpen.toggle();
    }
}
