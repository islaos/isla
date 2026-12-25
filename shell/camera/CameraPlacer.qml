// Where the floating camera sits: puts its window where it was left as it opens, follows the settings' shape and size, and remembers where the user moved or resized it to.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.camera
import "../services/camera/frame.js" as Rules

// The place is Hyprland's to tell and to set (HyprWindow): read on opening,
// when the pointer comes back after a move, and on a change of shape.
// `settled` is false until the window is in place, which keeps it
// invisible meanwhile.
Item {
    id: placer

    required property string title
    // The window's own size, as the compositor set it.
    required property size size
    readonly property var settings: FloatingCamera.settings
    readonly property var wanted: Rules.frame(settings.shape, Rules.fitting(settings.shape, settings.size, home))
    property bool settled: false
    property int tries: 0
    // The screen it is on: the focused one until its place is known.
    property var home: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

    function fits(width, height) {
        return Math.abs(width - wanted.width) <= 1 && Math.abs(height - wanted.height) <= 1;
    }

    // Sizes the window to `wanted` and puts it at `place`, on a screen.
    function put(win, place) {
        const at = Rules.placed(place, wanted.width, wanted.height, Quickshell.screens, home);
        hypr.put(win, at, wanted);
        keep(at, wanted);
    }

    function keep(at, frame) {
        home = Rules.screenAt(Quickshell.screens, at.x + frame.width / 2, at.y + frame.height / 2) ?? home;
        FloatingCamera.set("place", {
            x: at.x,
            y: at.y,
            width: frame.width,
            height: frame.height
        });
    }

    // The place the user left it at; a change of shape under way says it
    // itself.
    function remember() {
        if (settled && !hypr.reading)
            hypr.read(win => keep({
                    x: win.at[0],
                    y: win.at[1]
                }, {
                    width: win.size[0],
                    height: win.size[1]
                }));
    }

    // The settings changed its frame: the new one from the same corner.
    function reshape() {
        if (settled && !fits(size.width, size.height))
            hypr.read(win => put(win, Rules.anchored({
                    x: win.at[0],
                    y: win.at[1]
                }, {
                    width: win.size[0],
                    height: win.size[1]
                }, wanted, home)));
    }

    // The user resized it: the settings follow.
    function resized() {
        if (settled && !fits(size.width, size.height))
            FloatingCamera.set("size", Math.min(size.width, size.height));
        reshape();
        remember();
    }

    onWantedChanged: reshape()
    // For a change made while it was opening.
    onSettledChanged: reshape()
    onSizeChanged: resizing.restart()
    Component.onCompleted: open()

    // The saved place, from the corner the frame it had there was in: the
    // shape or size may have changed while it was closed.
    function saved() {
        const p = settings.place;
        const on = p ? Rules.screenAt(Quickshell.screens, p.x + p.width / 2, p.y + p.height / 2) : null;
        return on ? Rules.anchored(p, p, wanted, on) : null;
    }

    function open() {
        hypr.read(win => {
            put(win, saved());
            shown.restart();
        });
    }

    HyprWindow {
        id: hypr

        title: placer.title
        // Asked again until it maps, for 2 s.
        onMissing: {
            if (!placer.settled && ++placer.tries < 60)
                again.restart();
            else
                placer.settled = true;
        }
    }

    Timer {
        id: again

        interval: 30
        onTriggered: hypr.again()
    }
    // A frame or two for the compositor to apply the first place.
    Timer {
        id: shown

        interval: 60
        onTriggered: placer.settled = true
    }
    Timer {
        id: resizing

        interval: 250
        onTriggered: placer.resized()
    }
}
