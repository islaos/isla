// Dev only (isladevhidden): lists the input still live in a monitor's hidden island views, as a check that a view off screen takes nothing from the pill.
import QtQuick
import Quickshell.Io
import qs.services.island

// `scan(screen)` walks every Activity of that island's body that is not
// on screen and returns JSON, one entry per live input object:
// { view, kind, object, x, y, w, h (window pixels), takes }, where
// `takes` lists what it would still get: "press" (visible and enabled
// through its ancestors), "hover" (visible, its own flag on: Qt sends
// hover past a disabled ancestor), "focus" (holds active focus), "grab"
// (a handler mid-gesture). Pointer handlers are in no list QML can read:
// Isla.Probe (isla-native) lists them. Without it the scan answers
// "blind: ..." rather than a list, never a clean one; "no deck" without
// a deck on that screen. An empty list is the expected answer.
// `focus(screen)` answers the island window's active focus item and the
// view it sits in, as JSON { item, view } ("" for none), for checks that
// the keys came back where they were.
IpcHandler {
    id: dev

    property var probe: null
    property string blind: ""

    target: "isladevhidden"

    function load() {
        if (probe !== null || blind !== "")
            return;
        const c = Qt.createComponent(Qt.resolvedUrl("Probe.qml"), Component.PreferSynchronous, dev);
        if (c.status === Component.Ready)
            probe = c.createObject(dev);
        else
            blind = c.errorString().trim() || "Isla.Probe did not load";
        // A failed load stays failed: no retry, each with a component of its own.
        if (probe === null) {
            blind = blind || "Isla.Probe could not be created";
            c.destroy();
        }
    }

    function stage(deck) {
        const kids = deck && deck.shape ? deck.shape.children : [];
        for (const c of kids)
            if (c.activities !== undefined)
                return c;
        return null;
    }

    function isMouseArea(o) {
        return o.pressAndHoldInterval !== undefined;
    }

    function kindOf(o) {
        if (isMouseArea(o))
            return "MouseArea";
        if (o.flickableDirection !== undefined)
            return "Flickable";
        if (o.cursorPosition !== undefined)
            return "TextInput";
        if (o.containsDrag !== undefined)
            return "DropArea";
        return "";
    }

    // Enabled through every ancestor: an Item's `enabled` reads that way, a
    // MouseArea's only its own flag, so its parent answers for the rest.
    function live(item) {
        if (!item)
            return true;
        return isMouseArea(item) ? item.enabled && live(item.parent) : item.enabled;
    }

    function entry(view, item, kind, object, t) {
        const p = item.mapToItem(null, 0, 0);
        return {
            view: view,
            kind: kind,
            object: object,
            x: Math.round(p.x),
            y: Math.round(p.y),
            w: Math.round(item.width),
            h: Math.round(item.height),
            takes: t
        };
    }

    function itemTakes(item, kind) {
        const t = item.activeFocus ? ["focus"] : [];
        if (kind !== "" && item.visible && live(item))
            t.push("press");
        if (kind === "MouseArea" && item.visible && item.enabled && item.hoverEnabled)
            t.push("hover");
        return t;
    }

    function handlerTakes(item, h) {
        const t = h.active ? ["grab"] : [];
        if (h.enabled && item.visible && live(item))
            t.push("press");
        if (h.enabled && item.visible && h.type === "HoverHandler")
            t.push("hover");
        return t;
    }

    function walk(view, item, out) {
        const kind = kindOf(item);
        const t = itemTakes(item, kind);
        if (t.length > 0)
            out.push(entry(view, item, kind || "focus", String(item), t));
        for (const h of probe.handlers(item)) {
            const ht = handlerTakes(item, h);
            if (ht.length > 0)
                out.push(entry(view, item, h.type, String(h.handler), ht));
        }
        for (const c of item.children)
            walk(view, c, out);
    }

    function scan(screen: string): string {
        load();
        if (blind !== "")
            return "blind: " + blind;
        const body = stage(Decks.deck(screen));
        if (!body)
            return "no deck";
        const out = [];
        for (const a of body.activities)
            if (!a.shown)
                walk(a.name || String(a), a, out);
        return JSON.stringify(out);
    }

    function focus(screen: string): string {
        const body = stage(Decks.deck(screen));
        if (!body)
            return "no deck";
        const item = body.Window.activeFocusItem;
        let up = item;
        while (up && up.isActivity !== true)
            up = up.parent;
        return JSON.stringify({
            item: item ? String(item) : "",
            view: up ? up.name : ""
        });
    }
}
