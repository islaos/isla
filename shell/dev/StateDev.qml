// Dev IPC (target isladevstate): island settings, a clean reset, a held fake hover and an immediate idle return, for scene scripts.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island
import qs.services.state

// `qs ipc call isladevstate <fn> ...` (ISLA_DEV=1):
// - setPref(key, json): one island setting (gestures SPEC 8) through
//   IslaState.setIslandPref; `json` is the JSON value (setPref hover
//   '"expand"', setPref idleDelay 5000, setPref pinned true). The qs CLI
//   splits arguments at commas, so a bare string works too (setPref hover
//   expand) and lists are space separated (setPref expandWith "media event
//   weather"; a blank " " empties one: the CLI drops a bare "[]"). Returns "ok" or an error.
// - reset(): every island setting back to its default, every deck closed
//   (menu, edit, bubble card, view), bubbles merged, temporary glances and
//   Pendentes cleared, each deck on Início at rest.
// - hover(screen, on): "1"/"true"/"on" fakes the pointer over that pill
//   (deck.pillHovered, so the hover expansion and idle hold run), anything
//   else lets go. The real pointer overrides it when it moves.
// - idleNow(screen): fires the idle return now, as if idleDelay passed;
//   guards still hold it. Returns "rest" or "held".
Scope {
    id: dev

    readonly property var defaults: ({
            idleDelay: 8000,
            hover: "none",
            expandWith: ["clock", "event", "weather"],
            pinned: false,
            workspaces: false,
            wsNumber: false,
            trackPeek: true,
            showPlaying: true,
            hubLayout: null,
            spotifyEnabled: true,
            slackRestyle: true,
            sync: "monitor",
            // The mock's carousel (no VPN glance there): every glance it
            // shows is in the pill, so its scenes match wherever NordVPN is
            // installed.
            glanceOrder: ["home", "calendar", "timer", "media", "lyrics", "weather", "vpn"],
            glancePill: ["calendar", "timer", "media", "lyrics", "weather"],
            reducedMotion: false,
            language: "system",
            // The mock's sizes (notifications included, which ship at 1.2),
            // so scene shots compare with it.
            uiScale: 1,
            textScale: 1,
            noticeScale: 1
        })

    // Settings setPref also takes but reset leaves alone, so a scene run
    // keeps the theme it was started in (and Features its last look).
    readonly property var kept: ["appearance", "lightTheme", "darkTheme", "guideSeen"]

    // JSON, else (the qs CLI splits arguments at commas) a bare string, or
    // for list keys space separated names.
    function parse(key, text) {
        try {
            return JSON.parse(text);
        } catch (e) {
            return Array.isArray(defaults[key]) ? text.split(/\s+/).filter(s => s !== "") : text;
        }
    }

    // One deck back to Início at rest, nothing open around it.
    function calm(d) {
        d.dismissLayer();
        d.dismissLayer();
        d.dismissLayer();
        d.close("dev");
        for (const b of d.bubbles.list.slice())
            d.bubbles.merge(b.key);
        for (const e of d.bubbles.ears.slice())
            d.bubbles.dropEar(e.key);
        for (const t of d.temps.list.slice())
            d.temps.dismiss(t.key);
        d.idle.endFlash();
        d.idle.hoverWoke = false;
        d.pillHovered = false;
        d.localMove = d.currentKey !== "home";
        d.jumpTo("home");
        d.upper = "expanded";
        d.awake.target = 0;
        d.awake.snap();
    }

    IpcHandler {
        target: "isladevstate"

        function setPref(key: string, json: string): string {
            if (!(key in dev.defaults) && dev.kept.indexOf(key) < 0)
                return "unknown key " + key;
            IslaState.setIslandPref(key, dev.parse(key, json));
            return "ok";
        }

        // Calm first: leaving a still open edit mode applies it, which would
        // write a stale glanceOrder/glancePill over the defaults. Calm again
        // after, so Início rests in the default (unpinned) form.
        function reset(): string {
            for (const d of Decks.all)
                dev.calm(d);
            for (const key in dev.defaults)
                IslaState.setIslandPref(key, dev.defaults[key]);
            Pending.clear();
            for (const d of Decks.all)
                dev.calm(d);
            return "ok";
        }

        function hover(screen: string, on: string): string {
            const d = Decks.deck(screen);
            if (!d)
                return "no deck " + screen;
            d.pillHovered = on === "1" || on === "true" || on === "on";
            return "ok";
        }

        function idleNow(screen: string): string {
            const d = Decks.deck(screen);
            if (!d)
                return "no deck " + screen;
            return d.idle.fire() ? "rest" : "held";
        }
    }
}
