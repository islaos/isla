// The deck's timers: the idle return to rest (with its guards), the optional hover expansion and the workspace flash.
import QtQuick
import qs.services.attention
import qs.services.state

// SPEC 3.1: the idle timer runs only while every guard holds, restarts
// from zero when they hold again, and sends the island to its rest target
// (idleDelay 0: never). Hover does nothing unless IslaState.hover is
// "expand": then 150 ms over Home (no view, not pinned) shows the
// expanded composition and 400 ms away rests it. A workspace switch
// flashes the strip and clock for 1.2 s (held while hovered or pressed),
// unless a view, a bubble card or a temporary glance is up or workspaces
// are already on screen; from another glance Home flashes in its place
// and the glance comes back, crossfading 220 ms each way. A window asking
// for attention on this monitor (Attention) flashes too, even with the
// strip on screen: the flash names who asks.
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
    // The glance a flash took the pill from ("" when it flashed on Home).
    property string flashBack: ""
    readonly property bool flashing: flashTimer.running
    // Home is expanded because the pointer rests on it.
    property bool hoverWoke: false

    // The rest return, as when the timer fires; false when a guard holds.
    function fire() {
        if (!wanted)
            return false;
        deck.home.rest();
        deck.say("At rest");
        return true;
    }

    // Workspaces are on screen in Home's form `form`.
    function stripShown(form) {
        if (form === "rest")
            return IslaState.workspaces && !IslaState.wsNumber;
        return form === "expanded" && IslaState.expandWith.includes("workspaces");
    }

    // A workspace switch on this monitor.
    function flash() {
        const d = deck;
        show();
        const ws = d.monitor ? d.monitor.activeWorkspace : null;
        if (ws)
            d.say("Workspace " + ws.id);
    }

    // A window on this monitor asks for attention.
    function alert(toplevel) {
        show(true);
        deck.say(Attention.phrase(toplevel));
    }

    // `named`: the flash names a window asking for attention, which no
    // other form shows.
    function show(named) {
        const d = deck;
        if (d.busy || !d.current || d.current.kind === "temp")
            return;
        const home = d.currentKey === "home";
        if (home && !named && stripShown(d.awake.target === 1 ? d.upper : "rest"))
            return;
        if (!home) {
            flashBack = d.currentKey;
            d.upper = "flash";
            d.awake.target = 1;
            d.localMove = true;
            d.jumpTo("home", d.home.swapMs);
        } else {
            d.home.set("flash");
        }
        flashTimer.interval = 1200;
        flashTimer.restart();
    }

    function endFlash() {
        flashTimer.stop();
        flashBack = "";
    }

    // The flash is over: back to the glance it came from, else Home's
    // rest form. It waits while the pointer is on the island.
    function restore() {
        const d = deck;
        if (d.hovered || d.gesture) {
            flashTimer.interval = 400;
            flashTimer.restart();
            return;
        }
        const back = flashBack;
        endFlash();
        if (d.busy || d.currentKey !== "home" || d.upper !== "flash")
            return;
        if (back !== "" && d.indexOf(back) >= 0) {
            d.localMove = true;
            d.jumpTo(back, d.home.swapMs);
        } else {
            hoverWoke = false;
            d.home.set(IslaState.pinned ? "expanded" : "rest");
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

        // Only the pill wakes Home, not a bubble beside it.
        function onPillHoveredChanged() {
            if (IslaState.hover !== "expand")
                return;
            if (idle.deck.pillHovered) {
                leave.stop();
                enter.restart();
            } else {
                enter.stop();
                leave.restart();
            }
        }

        // A view opened from the hover expansion closed with the pointer
        // away: the expansion rests too.
        function onClosed() {
            if (idle.hoverWoke && !idle.deck.pillHovered)
                leave.restart();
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

    Connections {
        target: Attention

        function onRaised(toplevel) {
            const ws = toplevel.workspace;
            if (ws !== null && ws.monitor === idle.deck.monitor)
                idle.alert(toplevel);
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
        onTriggered: idle.fire()
    }

    Timer {
        id: enter

        interval: 150
        onTriggered: {
            const d = idle.deck;
            if (d.busy || IslaState.pinned || d.currentKey !== "home" || idle.flashBack !== "")
                return;
            idle.endFlash();
            idle.hoverWoke = true;
            d.home.set("expanded");
            d.say("Expanded pill");
        }
    }

    Timer {
        id: leave

        interval: 400
        onTriggered: {
            const d = idle.deck;
            if (!idle.hoverWoke || IslaState.pinned || d.busy || d.currentKey !== "home")
                return;
            idle.hoverWoke = false;
            if (d.upper === "expanded")
                d.home.set("rest");
        }
    }

    Timer {
        id: flashTimer

        onTriggered: idle.restore()
    }
}
