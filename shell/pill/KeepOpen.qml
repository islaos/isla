// The Keep open button: a drop hung left of an open app that keeps the app on screen while the user works behind it.
import QtQuick
import qs.pill.bubbles
import qs.services.state
import qs.ui
import qs.ui.motion

// Shown while the activity on screen can be kept open (canKeepOpen: the app
// views). It hangs left of the pill like an ear: outside the app, so it
// never covers the app's own controls, and away from the right side, where
// arrivals' ears hang while an app is open. 32 tall with a 16 bottom radius
// at the notification size (k, Theme.notice), 14 off the pill so its fillet
// and the pill's shoulder never meet. At rest a pin; hovered it widens away
// from the pill to say what a click does. Kept open, the pin sits on an
// accent disc. It comes out from behind the pill's edge with the app and
// goes back with it; reduced motion fades it in place.
Item {
    id: keep

    // The window's activity on screen, or null.
    required property Activity activity
    required property IslaShape shape

    readonly property bool available: activity !== null && activity.canKeepOpen
    readonly property bool on: available && activity.keptOpen
    // For the window's input mask: nothing while it is away.
    readonly property Item maskItem: available ? keep : null
    // Whether the window wants its focus grab now (IslaWindow).
    property bool grabWanted: false

    // The grab rested over a kept app, so Hyprland may have given the keys
    // to a window behind. A grab started then, with the layer on demand all
    // along, ends at once; so when the grab comes back (the launcher, the
    // menu card, keep open off) the layer opens the way it does from rest:
    // no keyboard for a moment (`reopening`), then on demand with the grab.
    property bool rested: false
    readonly property bool reopening: reopen.running
    onOnChanged: if (on && !grabWanted)
        rested = true
    onGrabWantedChanged: {
        if (!grabWanted) {
            if (on)
                rested = true;
        } else if (rested) {
            rested = false;
            reopen.restart();
        }
    }

    Timer {
        id: reopen

        interval: 50
    }

    readonly property real k: Theme.notice
    readonly property int size: Math.round(32 * k)
    readonly property int hang: Math.max(14, Math.round(14 * k))
    readonly property int pad: Math.round(12 * k)
    readonly property real openWidth: pad + Math.ceil(label.implicitWidth) + size
    readonly property bool reduced: Theme.reducedMotion
    property real fade: available ? 1 : 0

    // Keeps the app on screen open, or stops; false when nothing on screen
    // can be kept open.
    function toggle(): bool {
        if (!available)
            return false;
        activity.keptOpen = !activity.keptOpen;
        return true;
    }

    // 0 behind the pill's edge, 1 out.
    readonly property Spring out: Spring {
        target: keep.available ? 1 : 0
        response: keep.available ? 0.42 : 0.38
        dampingFraction: keep.available ? 0.66 : 0.86
        epsilon: 0.002
        window: keep.Window.window
    }
    readonly property Spring grow: Spring {
        target: hover.hovered && keep.available ? keep.openWidth : keep.size
        response: 0.3
        dampingFraction: 0.86
        epsilon: 0.1
        window: keep.Window.window
    }

    x: shape.x + shape.shoulder - hang - width + (reduced ? 0 : (1 - out.value) * (width + hang + 12))
    width: grow.value
    height: size
    opacity: reduced ? fade : 1
    visible: reduced ? fade > 0.01 : out.value > 0.01

    Behavior on fade {
        NumberAnimation {
            duration: 140
        }
    }

    BubbleBody {
        anchors.fill: parent
        innerLeft: false
        bottomRadius: Math.round(16 * keep.k)
        open: keep.shape.openness

        Text {
            id: label

            x: keep.pad
            anchors.verticalCenter: parent.verticalCenter
            opacity: Math.max(0, Math.min(1, (keep.width - keep.size) / Math.max(1, keep.openWidth - keep.size)))
            text: keep.on ? "Stop keeping open" : "Keep open"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13 * keep.k)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Rectangle {
            readonly property int inset: Math.round(4 * keep.k)

            anchors.right: parent.right
            anchors.rightMargin: inset
            anchors.verticalCenter: parent.verticalCenter
            width: keep.size - 2 * inset
            height: width
            radius: width / 2
            color: hover.hovered ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)

            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }

            // Kept open: the accent disc fades in by opacity over the fill.
            HoverFill {
                anchors.fill: parent
                radius: parent.radius
                color: Theme.accent
                on: keep.on
            }

            Glyph {
                anchors.centerIn: parent
                size: Math.round(15 * keep.k)
                text: keep.on ? Theme.glyph.keptOpen : Theme.glyph.keepOpen
                color: keep.on ? Theme.inkOnAccent : hover.hovered ? Theme.ink : Theme.inkDim
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: keep.toggle()
        }
    }

    HoverHandler {
        id: hover
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: "Keep open"
    Accessible.checkable: true
    Accessible.checked: on
    Accessible.onPressAction: toggle()
}
