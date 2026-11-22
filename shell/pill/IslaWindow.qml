// One island per monitor: the layer window, the morphing body and every Activity in it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.annotate
import qs.apps.calendar
import qs.apps.discord
import qs.apps.files
import qs.apps.mail
import qs.apps.slack
import qs.apps.settings
import qs.apps.spotify
import qs.apps.telegram
import qs.apps.viewer
import qs.apps.web.pick
import qs.apps.whatsapp
import qs.apps.ytmusic
import qs.control
import qs.glances.meeting
import qs.launcher
import qs.notifications
import qs.notifications.screen
import qs.osd
import qs.pairing
import qs.panel
import qs.pill.deck
import qs.pill.edit
import qs.pill.glances
import qs.services.nixos
import qs.services.state
import qs.session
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
    // The monitor's name and size. modelData goes null when the monitor
    // goes away, a moment before Variants deletes this window; these keep
    // their last value then (each reads itself), so nothing under the
    // window re-evaluates against a missing screen.
    readonly property string screenName: modelData ? modelData.name : screenName
    readonly property int screenWidth: modelData ? modelData.width : screenWidth
    readonly property int screenHeight: modelData ? modelData.height : screenHeight

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool launcherHere: IslaState.launcherOpen && IslaState.launcherScreen === screenName

    readonly property Activity current: body.current as Activity
    // An app view or the launcher: anything ranked above the panel that is
    // not the notification banner or a card over the scrim (the deck stays
    // as it is under the pairing card or the countdown, and comes back).
    readonly property bool appOpen: current !== null && current !== banner && !current.covers && current.priority > expanded.priority

    readonly property int compactHeight: 32

    // This monitor's state machine (gestures SPEC 2).
    Deck {
        id: deck

        screenName: win.screenName
        monitor: win.monitor
        shape: shape
        appOpen: win.appOpen
        bubbles.covered: win.current !== null && win.current.covers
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
    FrameRateCheck { screenName: win.screenName }

    // The panel takes the keys itself (its hub navigation).
    onCurrentChanged: {
        if (current === cardView)
            keys.forceActiveFocus();
    }

    screen: modelData
    anchors.top: true
    // Room for the largest state (Files or a web app), the shadow under it
    // and an ear on each side (up to 212 px plus its 8 px gap, at the
    // notifications' size), at the interface size, within the monitor.
    // Isla Viewer takes the whole monitor (less its margins, plus the
    // shadow), only while it is open here or leaving (Viewer.holds), so
    // the rest of the time the canvas stays small.
    // The views lay out in 100% pixels inside `stage`.
    implicitWidth: Viewer.holds(screenName) ? screenWidth : Math.min(screenWidth, Math.ceil(Theme.ui * Math.max(760, Math.max(files.implicitWidth, ...Array.from(pick.views, v => v.implicitWidth)) + 2 * Math.ceil(224 * Theme.notice))))
    // The web apps count their picker tray hanging under them.
    implicitHeight: Viewer.holds(screenName) ? screenHeight : Math.min(screenHeight, Math.ceil(Theme.ui * Math.max(520, files.implicitHeight + 48, ...Array.from(pick.views, v => v.implicitHeight + pick.gap + pick.trayHeight + 48))))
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
    // next open is a normal one, with no reopen step. A monitor that went
    // meanwhile has taken this island with it.
    onWantsKeyboardChanged: if (!wantsKeyboard)
        Qt.callLater(() => {
            if (win && !win.wantsKeyboard)
                keepOpen.rested = false;
        })
    // While the dialog asks for the NixOS switch's password, a click on
    // the island never takes the keyboard from its field (PolkitWindow
    // keeps the island in its grab then; NixSwitch.holdsIsland).
    WlrLayershell.keyboardFocus: keepOpen.reopening || NixSwitch.holdsIsland ? WlrKeyboardFocus.None : wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // A click anywhere outside the island ends the grab (DeckFocus), which
    // closes the deck's layer on top, else the keyboard activity; Esc and
    // launching close it from the inside. An app kept open (KeepOpen) drops
    // the grab: a click outside reaches the window behind and leaves the app
    // up, and a click back on the island (focus on demand) gives it the keys
    // again. A deck layer over a kept app still takes the grab, so an
    // outside click closes that layer and the app stays.
    readonly property bool keptOpen: current !== null && current.keptOpen
    readonly property bool grabWanted: wantsKeyboard && (!keptOpen || deck.wantsKeyboard)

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

        WebAppPick {
            id: pick

            shape: shape
            views: [whatsapp, slack, discord, telegram]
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
                // wanted), volume, microphone and brightness OSDs 40, the
                // panel, glance cards and the screens (notifications,
                // settings, Control center) 50, notification banner 90, Spotify, the web apps,
                // Files, Calendar, Mail, Settings and Isla Viewer 95 (never open together), launcher and
                // screen share picker 100 (the picker closes the launcher),
                // the Annotate toolbar 104, the session countdown 105 and
                // the Bluetooth pairing card 110 (over anything open).

                GlancePager {
                    id: pager

                    deck: deck
                    screenName: win.screenName
                }

                VolumeOsdView { screenName: win.screenName }
                MicOsdView { screenName: win.screenName }
                LayoutOsdView { screenName: win.screenName }
                BrightnessOsdView { screenName: win.screenName }
                DemoOsdView { screenName: win.screenName }

                ExpandedView {
                    id: expanded

                    screenName: win.screenName
                    deck: deck
                }

                GlanceCardView {
                    id: cardView

                    deck: deck
                    screenName: win.screenName
                }

                // Edit mode's chips row (48) while the deck edits.
                GlanceEditor { deck: deck }

                NotificationsView {
                    deck: deck
                    screenName: win.screenName
                }

                ControlView {
                    deck: deck
                    screenName: win.screenName
                }

                NotificationView {
                    id: banner

                    deck: deck
                    screenName: win.screenName
                }

                SpotifyActivity {
                    screenName: win.screenName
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

                // Discord's web app, opened from IPC (toggleDiscord, Super+G).
                DiscordView {
                    id: discord

                    output: win.modelData
                    picker: pick.tray
                }

                // Telegram Web A, opened from IPC (toggleTelegram, Super+T).
                TelegramView {
                    id: telegram

                    output: win.modelData
                    picker: pick.tray
                }

                // YouTube Music, opened from IPC (isla-ytmusic toggle, Super+Y).
                YouTubeMusicView { output: win.modelData }

                // Isla Files, opened from IPC (toggleFiles, Super+E).
                FilesView {
                    id: files

                    output: win.modelData
                }

                // Isla's calendar, opened from IPC (openCalendar, Super+Shift+C)
                // and the Calendar glance.
                CalendarView { output: win.modelData }

                // Mail, opened from IPC (toggleMail, Super+Shift+M), Home's
                // Mail button and a mail banner's Open.
                MailView { output: win.modelData }

                // The Settings app (SettingsApp: the launcher,
                // Super+Shift+comma, isla-settings, More settings).
                SettingsAppView {
                    output: win.modelData
                    deck: deck
                }

                // Isla Viewer (Viewer: the screenshot notification's Open,
                // isla-viewer, isla-open viewer for pictures and videos).
                ViewerView { output: win.modelData }

                LauncherView {
                    wanted: win.launcherHere
                }

                // The screen share picker, asked through IPC (pickShare) by
                // isla-share-picker when an app starts a screen share.
                SharePickerView {
                    screenName: win.screenName
                }

                // The countdown before Log out, Restart and Shut down
                // (services/power/Session) on the monitor it was asked on.
                SessionView {}

                // Annotate's toolbar (Super+Shift+D, isla-annotate) and,
                // while it runs, its drawing layer over this monitor.
                AnnotateView {
                    id: annotate

                    screenName: win.screenName
                }

                // The Bluetooth pairing card, asked by isla-system's agent
                // (services/bluetooth/Pairing) on the monitor that had the
                // focus; whatever it covers comes back after the answer.
                PairingView {
                    screenName: win.screenName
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

    // Annotate's blank pointer over the whole window (AnnotateView), a
    // child of the window from the start.
    IslandBlank {
        active: annotate.blanking
    }

    DeckFocus {
        window: win
        deck: deck
        keys: keys
        current: win.current
        grabWanted: win.grabWanted
        reopening: keepOpen.reopening
    }

    // The IPC's toggleKeepOpen: false when nothing on screen can be kept open.
    function toggleKeepOpen(): bool {
        return keepOpen.toggle();
    }
}
