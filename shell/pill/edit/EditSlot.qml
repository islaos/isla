// One chip of the editor row: slotted by the deck's order, lifted and dragged to reorder.
import QtQuick
import qs.services.state

EditChip {
    id: chip

    required property var owner
    required property real rowHeight
    required property string modelData
    readonly property int slot: owner.edit.order.indexOf(modelData)
    // The window x the drag began at, and the chip's x then.
    property real grabX: 0
    property real x0: 0
    property real baseX: 0

    name: modelData
    homeOnly: !owner.edit.inPill(modelData)
    focusRing: owner.keyboardFocus && owner.focusName === modelData
    jiggling: owner.shown
    // Not anchored to the parent: a chip losing it on a rebuild warned.
    y: (rowHeight - height) / 2
    x: lifted ? baseX : owner.slotX(slot)
    onImplicitWidthChanged: owner.setWidth(modelData, implicitWidth)
    Component.onCompleted: owner.setWidth(modelData, implicitWidth)
    onEyeClicked: owner.edit.toggle(modelData)
    onGrabbed: px => {
        owner.keyboardFocus = false;
        owner.focusName = modelData;
        grabX = px;
        x0 = x;
        baseX = x;
        lifted = true;
    }
    onDragged: px => {
        if (!lifted)
            return;
        baseX = x0 + px - grabX;
        owner.crossed(chip);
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
