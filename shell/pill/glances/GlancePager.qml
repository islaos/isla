pragma ComponentBehavior: Bound

// The resting island: the glance carousel, one page per deck entry, whose blended size drives the pill directly.
import QtQuick
import qs.pill
import qs.ui

// The pill's size is derived from the deck's position (SPEC 6): at a
// fractional position p the width, height and radius blend between the
// two glances either side, plus the rubber band past the ends (width +60
// px per glance over, at most +28). It is a `direct` Activity: once the
// morph into it settles, the window's springs follow this size frame by
// frame, so pill and content never drift.
//
// Pages are created once per entry key and kept while the key stays in
// the carousel, so a row's own state (timers, springs) survives reorders.
Activity {
    id: pager

    required property var deck
    required property string screenName

    property var pages: ({})
    readonly property var shape: shapeAt(deck.pos.value)
    // The content's vertical push while a refused pull or an up drag
    // stretches the pill; eases back on release.
    property real stretch: input.stretch

    Behavior on stretch {
        enabled: !input.pressed
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    name: "glances" // i18n: not text
    priority: 0
    wanted: true
    fill: true
    direct: true
    implicitWidth: shape.w
    implicitHeight: shape.h
    radius: shape.r

    function sizeOf(entry) {
        const p = entry ? pages[entry.key] : null;
        return p ? {
            w: p.rowWidth,
            h: p.rowHeight,
            r: p.rowRadius
        } : {
            w: 120,
            h: 32,
            r: 16
        };
    }

    function shapeAt(p) {
        const list = deck.entries;
        const n = list.length;
        if (n === 0)
            return sizeOf(null);
        const q = Math.max(0, Math.min(n - 1, p));
        const i0 = Math.floor(q);
        const i1 = Math.min(i0 + 1, n - 1);
        const f = q - i0;
        const a = sizeOf(list[i0]);
        const b = sizeOf(list[i1]);
        const over = p < 0 ? -p : p > n - 1 ? p - (n - 1) : 0;
        return {
            w: a.w + (b.w - a.w) * f + Math.min(28, over * 60),
            h: a.h + (b.h - a.h) * f,
            r: a.r + (b.r - a.r) * f
        };
    }

    // Creates a page for every new key, hands kept pages their fresh
    // entry, and destroys the pages of keys that left.
    function sync() {
        const next = {};
        for (const e of deck.entries) {
            let p = pages[e.key];
            if (p)
                p.entry = e;
            else
                p = pageComponent.createObject(stage, {
                    entry: e
                });
            next[e.key] = p;
        }
        for (const key in pages)
            if (!next[key])
                pages[key].destroy();
        pages = next;
    }

    Component.onCompleted: sync()

    Connections {
        target: pager.deck

        function onEntriesChanged() {
            pager.sync();
        }
    }

    // Under the pages, so a row's own buttons and wheel handlers (the
    // volume glyph) take their input first.
    PillWheel {
        anchors.fill: parent
        deck: pager.deck
    }

    PillInput {
        id: input

        anchors.fill: parent
        deck: pager.deck
    }

    // The row leaves fast (110 ms) and comes back once the island is nearly
    // closed: 160 ms late, 180 ms in (the mock's restRow), opacity only.
    Reveal {
        anchors.fill: parent
        shown: pager.shown
        delay: 160
        inDuration: 180
        outDuration: 110
        fromScale: 1
        transform: Translate {
            y: pager.stretch
        }

        Item {
            id: stage

            anchors.fill: parent
        }
    }

    Component {
        id: pageComponent

        GlancePage {
            deck: pager.deck
            screenName: pager.screenName
            travel: pager.shape.w * 0.6
        }
    }

}
