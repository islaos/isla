pragma ComponentBehavior: Bound

// Edit mode on the island: a 56 px row of glance chips to reorder by dragging and move between the pill and Home only with the eye, and an accent Done.
import QtQuick
import qs.pill
import qs.services.state
import qs.ui

// SPEC 4.6 (mock src/engine/edit.js, engine.css .f-edit). Wanted while
// deck.edit.on; padding 0 10, chips 6 apart, Done 8 after them. A
// dragged chip follows the pointer and swaps slots once its centre
// crosses a neighbour's centre; the others slide 220 ms OutCubic. Keys:
// Left/Right move the focused chip, Tab picks one, H or Space toggles
// Show in pill / Home only,
// Enter and Esc apply. The deck's EditState holds the order.
Activity {
    id: editor

    required property var deck
    readonly property var edit: deck.edit

    // Every chip's width by name, for the slot positions.
    property var widths: ({})
    property string focusName: ""
    property bool keyboardFocus: false
    // The chips of this session, taken when edit mode starts.
    property var names: []
    readonly property real chipsWidth: slotX(edit.order.length) - (edit.order.length > 0 ? 6 : 0)

    name: "edit"
    priority: 48
    wanted: edit.on
    radius: 26
    implicitWidth: 10 + chipsWidth + 8 + done.width + 10
    implicitHeight: 56

    function slotX(slot) {
        let x = 0;
        for (let i = 0; i < slot && i < edit.order.length; i++)
            x += (widths[edit.order[i]] ?? 0) + 6;
        return x;
    }

    function setWidth(name, w) {
        if (widths[name] === w)
            return;
        const next = Object.assign({}, widths);
        next[name] = w;
        widths = next;
    }

    function keyPressed(event) {
        const order = edit.order;
        const i = order.indexOf(focusName);
        keyboardFocus = true;
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
            edit.move(focusName, i + (event.key === Qt.Key_Left ? -1 : 1));
        else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
            focusName = order[(i + (event.key === Qt.Key_Tab ? 1 : -1) + order.length) % order.length];
        else if (event.key === Qt.Key_H || event.key === Qt.Key_Space)
            edit.toggle(focusName);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Escape)
            edit.exit(true);
        else
            return;
        event.accepted = true;
    }

    onWantedChanged: {
        if (wanted)
            names = edit.order.slice();
    }

    onShownChanged: {
        if (!shown)
            return;
        focusName = edit.order[0] ?? "";
        keyboardFocus = false;
        Qt.callLater(() => keys.forceActiveFocus());
    }

    Item {
        id: keys

        focus: true
        Keys.onPressed: event => editor.keyPressed(event)
    }

    Reveal {
        anchors.fill: parent
        shown: editor.shown
        delay: 40
        fromScale: 0.96

        Item {
            id: chips

            x: 10
            width: editor.chipsWidth
            height: parent.height

            Repeater {
                // Fixed for the session, so a reorder never rebuilds the
                // chips (the dragged one keeps its grab).
                model: editor.names

                EditChip {
                    id: chip

                    required property string modelData
                    readonly property int slot: editor.edit.order.indexOf(modelData)
                    // The window x the drag began at, and the chip's x then.
                    property real grabX: 0
                    property real x0: 0
                    property real baseX: 0

                    name: modelData
                    homeOnly: !editor.edit.inPill(modelData)
                    focusRing: editor.keyboardFocus && editor.focusName === modelData
                    jiggling: editor.shown
                    // Not anchored to the parent: a chip losing it on a rebuild warned.
                    y: (chips.height - height) / 2
                    x: lifted ? baseX : editor.slotX(slot)
                    onImplicitWidthChanged: editor.setWidth(modelData, implicitWidth)
                    Component.onCompleted: editor.setWidth(modelData, implicitWidth)
                    onEyeClicked: editor.edit.toggle(modelData)
                    onGrabbed: px => {
                        editor.keyboardFocus = false;
                        editor.focusName = modelData;
                        grabX = px;
                        x0 = x;
                        baseX = x;
                        lifted = true;
                    }
                    onDragged: px => {
                        if (!lifted)
                            return;
                        baseX = x0 + px - grabX;
                        editor.crossed(chip);
                    }
                    onDropped: lifted = false

                    Behavior on x {
                        enabled: !chip.lifted
                        NumberAnimation {
                            duration: Theme.reducedMotion ? 0 : 220
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }

        EditDone {
            id: done

            x: 10 + editor.chipsWidth + 8
            anchors.verticalCenter: parent.verticalCenter
            onClicked: editor.edit.exit(true)
        }
    }

    // Swaps the lifted chip with a neighbour once its centre passes the
    // neighbour's centre.
    function crossed(chip) {
        const order = edit.order;
        const mid = chip.baseX + chip.width / 2;
        const next = order[chip.slot + 1];
        const prev = order[chip.slot - 1];
        if (next !== undefined && mid > slotX(chip.slot + 1) + (widths[next] ?? 0) / 2)
            edit.move(chip.name, chip.slot + 1);
        else if (prev !== undefined && mid < slotX(chip.slot - 1) + (widths[prev] ?? 0) / 2)
            edit.move(chip.name, chip.slot - 1);
    }
}
