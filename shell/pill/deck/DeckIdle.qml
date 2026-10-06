// The deck's timers: the idle return to rest (with its guards), the optional hover expansion and the workspace flash.
import QtQuick
import qs.services.state

// SPEC 3.1: the idle timer runs only while every guard holds, restarts
// from zero when they hold again, and sends the island to its rest target.
// Hover does nothing unless IslaState.hover is "expand": then 150 ms over
// Início shows the expanded composition and 400 ms away rests it. A
// workspace switch flashes the strip and clock for 1.2 s (held while
// hovered or pressed), unless workspaces are already on screen.
Item {
    id: idle

    required property var deck

    // Every guard of SPEC 3.1.
    readonly property bool wanted: {
        const d = deck;
        const e = d.current;
        if (IslaState.idleDelay <= 0 || !e)
            return false;
        if (d.hovered || d.gesture || d.busy || d.moving || d.home.atRest)
            return false;
        if (e.kind === "temp" || e.kind === "live")
            return false;
        const def = d.defOf(e);
        return !(def && def.busyGuard);
    }
    // The form to go back to after a flash, and the glance it came from.
    property string flashPrev: ""
    property string flashBack: ""
    property bool hoverWoke: false

    function flash() {
        const d = deck;
        if (d.busy || !d.current || d.current.kind === "temp")
            return;
        const home = d.currentKey === "home";
        const prev = d.awake.target === 1 ? d.upper : "rest";
        const shown = home && ((prev === "rest" && IslaState.workspaces && !IslaState.wsNumber) || (prev === "expanded" && IslaState.expandWith.includes("workspaces")));
        if (shown)
            return;
        if (!home) {
            if (flashBack === "")
                flashBack = d.currentKey;
            d.upper = "flash";
            d.awake.target = 1;
            d.awake.snap();
            d.jumpTo("home", 220);
        } else {
            d.home.set("flash");
        }
        if (flashPrev === "")
            flashPrev = prev;
        flashTimer.interval = 1200;
        flashTimer.restart();
    }

    function restore() {
        const d = deck;
        if (d.hovered || d.gesture) {
            flashTimer.interval = 400;
            flashTimer.restart();
            return;
        }
        const was = flashPrev;
        const back = flashBack;
        flashPrev = "";
        flashBack = "";
        if (d.busy || d.currentKey !== "home")
            return;
        if (back !== "" && d.indexOf(back) >= 0) {
            d.jumpTo(back, 220);
            d.upper = "expanded";
            d.awake.target = IslaState.pinned ? 1 : 0;
            d.awake.snap();
        } else {
            d.home.set(was === "flash" || was === "" ? "rest" : was);
        }
    }

    onWantedChanged: {
        if (wanted)
            timer.restart();
        else
            timer.stop();
    }

    Connections {
        target: idle.deck

        // Only the pill wakes Início, not a bubble beside it.
        function onPillHoveredChanged() {
            const d = idle.deck;
            if (IslaState.hover !== "expand")
                return;
            if (d.pillHovered) {
                leave.stop();
                enter.restart();
            } else {
                enter.stop();
                leave.restart();
            }
        }
    }

    // Hyprland reports the monitor's workspace once at startup; only a
    // switch after that flashes.
    Connections {
        target: idle.deck.monitor
        enabled: !startup.running

        function onActiveWorkspaceChanged() {
            idle.flash();
        }
    }

    Timer {
        id: startup

        interval: 1500
        running: true
    }

    Timer {
        id: timer

        interval: Math.max(1, IslaState.idleDelay)
        onTriggered: {
            if (idle.wanted) {
                idle.deck.home.rest();
                idle.deck.say("Repouso");
            }
        }
    }

    Timer {
        id: enter

        interval: 150
        onTriggered: {
            const d = idle.deck;
            if (d.openView !== "" || d.appOpen || IslaState.pinned || d.currentKey !== "home")
                return;
            idle.hoverWoke = true;
            d.home.set("expanded");
        }
    }

    Timer {
        id: leave

        interval: 400
        onTriggered: {
            const d = idle.deck;
            if (!idle.hoverWoke || IslaState.pinned || d.openView !== "" || d.currentKey !== "home" || d.upper !== "expanded")
                return;
            idle.hoverWoke = false;
            d.home.set("rest");
        }
    }

    Timer {
        id: flashTimer

        onTriggered: idle.restore()
    }
}
