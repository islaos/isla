pragma ComponentBehavior: Bound

// The quick actions card under the pill or a bubble: a black list of a glance's actions, joined by a concave neck.
import QtQuick
import QtQuick.Effects
import qs.glances
import qs.services.state
import qs.ui

// SPEC 4.4 (mock src/engine/menu.js, engine.css .f-qa). The rows are the
// def's actions(entry) plus "Pop out as bubble" (a bubbleable glance on
// the pill) or "Return to island" (on a bubble), each run as
// run(deck, entry); `keep` rows flash and leave the card open. The card
// (min 220 wide, radius 20, padding 4 6 6, a 30 px dim head) springs from
// scale 0.86 in 340 ms with a back-out after 40 ms, the neck (40 x 12)
// unrolls in 260 ms OutCubic; both leave in 180 ms InQuad. Keyboard:
// arrows move, Enter runs, Esc closes; opened by key, the first row has
// the focus. `maskItems` (card and neck) feed the window's input mask.
Item {
    id: qa

    required property var deck
    required property Item shape
    readonly property IslaShape pill: shape as IslaShape

    readonly property var menu: deck.menu
    readonly property bool open: menu.open
    readonly property var maskItems: body.visible ? [card, neck] : []

    // What the card shows, kept while it fades out.
    property var entry: null
    property string target: "pill"
    readonly property var def: entry ? Glances.def(entry.id) : null
    // Bumped after a `keep` row runs: the def's head and rows are asked
    // again (a toggle's label and glyph change in place).
    property int revision: 0
    readonly property var head: revision >= 0 && def ? headOf(def, entry) : ({})
    readonly property var rows: revision >= 0 && def ? rowsOf(def, entry, target) : []
    property int focusIndex: -1
    property int flashIndex: -1

    // The widest line: the head (padding 12 each side) or a row.
    function widest() {
        let w = headRow.implicitWidth + 24;
        for (let i = 0; i < rowRepeater.count; i++) {
            const it = rowRepeater.itemAt(i);
            if (it)
                w = Math.max(w, it.implicitWidth);
        }
        return w;
    }

    function headOf(d, e) {
        return typeof d.menuHead === "function" ? d.menuHead(e) : {
            glyph: d.glyph,
            text: d.label
        };
    }

    function rowsOf(d, e, where) {
        const list = d.actions(e).slice();
        const b = deck.bubbles;
        if (where === "bubble")
            list.push({
                glyph: String.fromCodePoint(0xF005D),
                label: "Return to island",
                hint: "Delete",
                run: (dk, en) => dk.bubbles.merge(en.key)
            });
        else if (d.bubbleable && (typeof b.canBubble !== "function" || b.canBubble(e.key)))
            list.push({
                glyph: String.fromCodePoint(0xF0403),
                label: "Pop out as bubble",
                hint: "drag \u2193",
                run: (dk, en) => dk.bubbles.detach(en.key)
            });
        return list;
    }

    // The point the card hangs from: under the bubble's body, else the
    // pill's bottom centre.
    function anchorOf() {
        const b = deck.bubbles;
        if (target === "bubble" && typeof b.rectOf === "function") {
            const r = b.rectOf(menu.key || (entry ? entry.key : ""));
            if (r)
                return Qt.point(r.x + r.w / 2, r.y + r.h);
        }
        return Qt.point(pill.x + pill.shoulder + pill.bodyWidth / 2, pill.bodyHeight);
    }

    function run(i) {
        const a = rows[i];
        if (!a)
            return;
        const e = entry;
        if (!a.keep)
            menu.hide();
        a.run(deck, e);
        if (a.keep) {
            revision++;
            flashIndex = i;
            flash.restart();
        }
    }

    function keyPressed(event) {
        const n = rows.length;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            const dir = event.key === Qt.Key_Down ? 1 : -1;
            focusIndex = focusIndex < 0 ? (dir > 0 ? 0 : n - 1) : (focusIndex + dir + n) % n;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
            run(focusIndex);
        else if (event.key === Qt.Key_Escape)
            deck.pressEscape();
        else
            return;
        event.accepted = true;
    }

    onOpenChanged: {
        if (!open)
            return;
        entry = menu.entry();
        target = menu.target;
        focusIndex = menu.how === "key" ? 0 : -1;
        if (def)
            deck.say(def.label + " actions, " + rows.length + (rows.length === 1 ? " item" : " items"));
        Qt.callLater(() => card.forceActiveFocus());
    }

    Timer {
        id: flash

        interval: 220
        onTriggered: qa.flashIndex = -1
    }

    Item {
        id: body

        readonly property point at: qa.anchorOf()

        x: Math.round(at.x - width / 2)
        y: Math.round(at.y)
        width: card.width
        height: 12 + card.height
        visible: card.opacity > 0.001 || neckScale.yScale > 0.001
        state: qa.open && qa.entry ? "shown" : ""

        MenuNeck {
            id: neck

            anchors.horizontalCenter: parent.horizontalCenter
            transform: Scale {
                id: neckScale

                yScale: 0
            }
        }

        RectangularShadow {
            anchors.fill: card
            radius: 20
            blur: 30
            offset.y: 10
            color: Theme.shadow
            opacity: card.opacity
            scale: card.scale
            transformOrigin: Item.Top
        }

        FocusScope {
            id: card

            y: 12
            width: Math.max(220, qa.widest() + 12)
            height: column.implicitHeight + 10
            opacity: 0
            scale: 0.86
            transformOrigin: Item.Top
            Keys.onPressed: event => qa.keyPressed(event)

            // Island material: the card is a view on the pill, so the sheet.
            Rectangle {
                anchors.fill: parent
                radius: 20
                color: Theme.sheet
            }

            Column {
                id: column

                x: 6
                y: 4
                width: parent.width - 12

                Reveal {
                    width: parent.width
                    height: 30
                    implicitWidth: headRow.implicitWidth
                    shown: body.state === "shown"
                    delay: 20
                    fromScale: 0.96

                    MenuHead {
                        id: headRow

                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        head: qa.head
                    }
                }

                Repeater {
                    id: rowRepeater

                    // A count, so a refresh after a keep row updates the
                    // rows in place instead of replaying their reveal.
                    model: qa.rows.length

                    Reveal {
                        id: slot

                        required property int index

                        width: column.width
                        height: 34
                        implicitWidth: row.implicitWidth
                        shown: body.state === "shown"
                        delay: 50 + index * 35
                        fromScale: 0.96

                        QuickActionRow {
                            id: row

                            width: parent.width
                            action: qa.rows[slot.index] ?? ({})
                            focused: qa.focusIndex === slot.index
                            flashing: qa.flashIndex === slot.index
                            onTriggered: qa.run(slot.index)
                        }
                    }
                }
            }

            HoverHandler {
                onHoveredChanged: qa.menu.hovered = hovered && qa.open
            }
        }

        states: State {
            name: "shown"

            PropertyChanges {
                card.opacity: 1
                card.scale: 1
                neckScale.yScale: 1
            }
        }

        transitions: [
            Transition {
                to: "shown"

                NumberAnimation {
                    target: neckScale
                    property: "yScale"
                    duration: Theme.reducedMotion ? 0 : 260
                    easing.type: Easing.OutCubic
                }
                SequentialAnimation {
                    PauseAnimation {
                        duration: Theme.reducedMotion ? 0 : 40
                    }
                    ParallelAnimation {
                        NumberAnimation {
                            target: card
                            property: "scale"
                            duration: Theme.reducedMotion ? 0 : 340
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.4
                        }
                        NumberAnimation {
                            target: card
                            property: "opacity"
                            duration: Theme.reducedMotion ? 140 : 200
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            },
            Transition {
                from: "shown"

                NumberAnimation {
                    targets: [card, neckScale]
                    properties: "scale,yScale,opacity"
                    duration: Theme.reducedMotion ? 140 : 180
                    easing.type: Easing.InQuad
                }
            }
        ]
    }
}
