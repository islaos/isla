// Home's forms on one island: wake into the expanded or flash layer, rest, pin, and the rest target.
import QtQuick
import qs.services.state

// The rest form is the minimal pill, or the expanded composition while
// Pin expanded pill pinned it (IslaState.pinned). The rest target is the first live
// activity in the carousel, else Home in its rest form. Off screen after
// a far jump, Home goes back to its rest form, so it never comes back
// showing a stale flash.
QtObject {
    id: home

    required property var deck

    // Home's awake level in its rest form.
    readonly property real restAwake: IslaState.pinned ? 1 : 0
    // The crossfade between two upper layers, in place.
    readonly property int swapMs: Theme.reducedMotion ? 140 : 220

    // The island shows its rest target in its rest form.
    readonly property bool atRest: {
        const d = deck;
        const t = restTarget();
        if (!t || d.currentKey !== t.key)
            return false;
        if (t.key !== "home")
            return true;
        return IslaState.pinned ? d.awake.target === 1 && d.upper === "expanded" : d.awake.target === 0;
    }

    // Wakes Home into its upper layer (growing pair 0.44 / 0.74), or
    // rests it (shrinking pair 0.38 / 0.86). Reduced motion snaps it.
    function wake(on) {
        const a = deck.awake;
        a.response = on ? 0.44 : 0.38;
        a.dampingFraction = on ? 0.74 : 0.86;
        a.target = on ? 1 : 0;
    }

    // Home's form: "rest", "expanded" or "flash". Between two upper
    // layers the content crossfades in place (220 ms) while the pill
    // springs to the new width (a jump to the same glance).
    function set(form) {
        const d = deck;
        if (form === "rest")
            return wake(false);
        if (d.upper !== form && d.awake.value > 0.05 && d.currentKey === "home") {
            d.upper = form;
            d.awake.target = 1;
            d.jump(d.index, swapMs);
            return;
        }
        d.upper = form;
        wake(true);
    }

    // The island starts on Home in its rest form, without motion.
    function place() {
        const d = deck;
        const i = d.indexOf("home");
        if (i >= 0) {
            d.index = i;
            d.pos.target = i;
            d.pos.snap();
        }
        d.awake.target = IslaState.pinned ? 1 : 0;
        d.awake.snap();
    }

    function restTarget() {
        const list = deck.entries;
        return list.find(e => e.kind === "live") ?? list.find(e => e.key === "home") ?? null;
    }

    // Back to the resting pill, crossfading in place for 300 ms with the
    // pill on its shrinking pairs (no slide through glances).
    function rest() {
        const d = deck;
        d.menu.hide();
        const t = restTarget();
        if (!t)
            return;
        if (d.currentKey !== t.key) {
            if (t.key === "home") {
                d.upper = "expanded";
                d.awake.target = restAwake;
            }
            d.localMove = true;
            d.jumpTo(t.key);
        } else if (t.key === "home") {
            set(IslaState.pinned ? "expanded" : "rest");
        }
    }

    // Pin expanded pill (Home's quick action) on this monitor, after the setting
    // flipped: pinning from another glance crossfades to Home. Every
    // monitor on Home follows the setting (onPinnedChanged).
    function pinHere() {
        const d = deck;
        d.say(IslaState.pinned ? qsTrId("pill.deckHome.expandedPillPinned") : qsTrId("pill.deckHome.minimalPill"));
        if (!IslaState.pinned || d.currentKey === "home")
            return;
        d.upper = "expanded";
        d.awake.target = 1;
        d.localMove = true;
        d.jumpTo("home");
    }

    readonly property Connections pinned: Connections {
        target: IslaState

        function onPinnedChanged() {
            const d = home.deck;
            d.idle.endFlash();
            d.idle.hoverWoke = false;
            if (d.currentKey === "home")
                home.set(IslaState.pinned ? "expanded" : "rest");
        }
    }

    readonly property Connections jumps: Connections {
        target: home.deck

        function onJumpingChanged() {
            const d = home.deck;
            if (d.jumping || d.currentKey === "home")
                return;
            d.upper = "expanded";
            d.awake.target = home.restAwake;
            d.awake.snap();
        }
    }
}
