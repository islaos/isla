// One island per monitor: the layer window, the morphing body and every Activity in it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.annotate
import qs.apps.viewer
import qs.apps.web.pick
import qs.glances.meeting
import qs.pill.deck
import qs.pill.glances
import qs.pill.island
import qs.services.nixos
import qs.services.state
import qs.ui

// One island per monitor. The layer surface is a fixed transparent canvas
// big enough for the largest state, so the compositor never resizes it while
// the pill morphs; the input mask follows the pill, so everything around it
// stays clickable.
//
// What the pill shows is decided by its activities (Activity):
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

    readonly property Activity current: shape.body.current as Activity
    // An app view or the launcher: anything ranked above the panel that is
    // not the notification banner or a card over the scrim (the deck stays
    // as it is under the pairing card or the countdown, and comes back).
    readonly property bool appOpen: current !== null && current !== shape.body.banner && !current.covers && current.priority > shape.body.expanded.priority

    readonly property int compactHeight: 32

    // This monitor's state machine (gestures SPEC 2).
    Deck {
        id: deck

        screenName: win.screenName
        monitor: win.monitor
        shape: shape
        appOpen: win.appOpen
        bubbles.covered: win.current !== null && win.current.covers
        onJumpStarting: target => motion.prepareJump(shape.body.pager.shapeAt(target))
    }

    PillMotion {
        id: motion

        current: win.current
        pager: shape.body.pager
        deck: deck
        restHeight: win.compactHeight
    }

    // A log line on whether this island animates at its monitor's rate.
    FrameRateCheck {
        screenName: win.screenName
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
    implicitWidth: Viewer.holds(screenName) ? screenWidth : Math.min(screenWidth, Math.ceil(Theme.ui * Math.max(760, Math.max(shape.body.files.implicitWidth, ...Array.from(pick.views, v => v.implicitWidth)) + 2 * Math.ceil(224 * Theme.notice))))
    // The web apps count their picker tray hanging under them.
    implicitHeight: Viewer.holds(screenName) ? screenHeight : Math.min(screenHeight, Math.ceil(Theme.ui * Math.max(520, shape.body.files.implicitHeight + 48, ...Array.from(pick.views, v => v.implicitHeight + pick.gap + pick.trayHeight + 48))))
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
    KeyboardPolicy {
        id: kb

        current: win.current
        pager: shape.body.pager
        cardView: shape.body.cardView
        deck: deck
        keys: keys
        keepOpen: keepOpen
    }
    // While the dialog asks for the NixOS switch's password, a click on
    // the island never takes the keyboard from its field (PolkitWindow
    // keeps the island in its grab then; NixSwitch.holdsIsland).
    WlrLayershell.keyboardFocus: keepOpen.reopening || NixSwitch.holdsIsland ? WlrKeyboardFocus.None : kb.wantsKeyboard || kb.restKeys ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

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
            views: shape.body.webViews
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
            grabWanted: kb.grabWanted
        }

        IslandCore {
            id: shape

            x: Math.round((stage.width - width) / 2)
            bodyWidth: motion.width
            bodyHeight: motion.height
            radius: motion.radius
            openness: Math.max(0, Math.min(1, (motion.height - win.compactHeight) / 40))
            win: win
            motion: motion
            deck: deck
            picker: pick.tray
        }

        // Takes Esc while a glance card or a deck layer (menu, bubble card,
        // edit) holds the keyboard, and the resting pill's keys when hovered.
        RestKeys {
            id: keys
            deck: deck
            live: kb.restKeys
        }

        // Screen reader (gestures SPEC 7): a focusable group over the pill
        // with the deck's polite live region.
        DeckVoice {
            deck: deck
            shape: shape
        }
    }

    // Annotate's blank pointer over the whole window (AnnotateView), a
    // child of the window from the start.
    IslandBlank {
        active: shape.body.annotate.blanking
    }

    DeckFocus {
        window: win
        deck: deck
        keys: keys
        current: win.current
        grabWanted: kb.grabWanted
        reopening: keepOpen.reopening
    }

    // The IPC's toggleKeepOpen: false when nothing on screen can be kept open.
    function toggleKeepOpen(): bool {
        return keepOpen.toggle();
    }
}
