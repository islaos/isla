// Início's forms on one island: wake into the expanded or flash layer, rest, pin, and the rest target.
import QtQuick
import qs.services.state

// The rest form is the minimal pill, or the expanded composition while
// Super+I pinned it (IslaState.pinned). The rest target is the first live
// activity in the carousel, else Início in its rest form.
QtObject {
    id: home

    required property var deck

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

    // Wakes Início into its upper layer (growing pair 0.44 / 0.74), or
    // rests it (shrinking pair 0.38 / 0.86).
    function wake(on) {
        const a = deck.awake;
        a.response = on ? 0.44 : 0.38;
        a.dampingFraction = on ? 0.74 : 0.86;
        a.target = on ? 1 : 0;
    }

    // Início's form: "rest", "expanded" or "flash". Between two upper
    // layers it crossfades in place (220 ms) while the width springs.
    function set(form) {
        const d = deck;
        if (form === "rest")
            return wake(false);
        if (d.upper !== form && d.awake.value > 0.05 && d.currentKey === "home") {
            d.upper = form;
            d.awake.target = 1;
            return;
        }
        d.upper = form;
        wake(true);
    }

    function restTarget() {
        const list = deck.entries;
        return list.find(e => e.kind === "live") ?? list.find(e => e.key === "home") ?? null;
    }

    // Back to the resting pill, crossfading (no slide through glances).
    function rest() {
        const d = deck;
        d.menu.hide();
        const t = restTarget();
        if (!t)
            return;
        if (d.currentKey !== t.key) {
            if (t.key === "home")
                d.upper = "expanded";
            d.awake.target = IslaState.pinned ? 1 : 0;
            d.jumpTo(t.key);
        } else if (t.key === "home") {
            set(IslaState.pinned ? "expanded" : "rest");
        }
    }

    // Super+I on this monitor: pinning from another glance crossfades to
    // Início first. Every monitor follows the setting (onPinnedChanged).
    function pinHere() {
        const d = deck;
        if (!IslaState.pinned || d.currentKey === "home")
            return;
        d.upper = "expanded";
        d.awake.target = 1;
        d.awake.snap();
        d.jumpTo("home");
    }

    readonly property Connections pinned: Connections {
        target: IslaState

        function onPinnedChanged() {
            if (home.deck.currentKey === "home")
                home.set(IslaState.pinned ? "expanded" : "rest");
        }
    }
}
