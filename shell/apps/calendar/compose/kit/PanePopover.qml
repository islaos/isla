// A popover drawn inside a pane: shown while view.popover is its name, 6 px under (or over) its anchor, closed by a press outside.
import QtQuick
import qs.services.state

// Fill the pane with it; put the menu inside. open(anchor) names it in the
// view's popover, so the view's Esc (closeTop) closes it like any other.
Item {
    id: pop

    required property var view
    property string name
    property Item anchor: null
    // "left": the menu's left edge on the anchor's; "right": right edges.
    property string align: "left"
    // Off for lists under a text field that keeps the keyboard (the time list).
    property bool grabsFocus: true
    readonly property bool shown: view.popover === name && anchor !== null
    default property alias content: holder.data

    function open(item) {
        anchor = item;
        view.openPopover(name, item, align);
    }
    function close() {
        if (view.popover === name)
            view.closePopover();
    }
    function place() {
        if (!anchor)
            return;
        const w = holder.childrenRect.width;
        const h = holder.childrenRect.height;
        const p = anchor.mapToItem(pop, 0, 0);
        const left = align === "right" ? p.x + anchor.width - w : p.x;
        holder.x = Math.max(0, Math.min(left, width - w));
        const below = p.y + anchor.height + 6;
        holder.y = below + h <= height ? below : Math.max(0, p.y - 6 - h);
    }

    anchors.fill: parent
    z: 40
    visible: shown || holder.opacity > 0.01
    onShownChanged: {
        if (shown) {
            place();
            Qt.callLater(place);
            if (grabsFocus)
                holder.forceActiveFocus();
        }
    }

    // A press outside closes it and goes on to what is under it; a left press
    // on the anchor only closes (the anchor would reopen it); other buttons on
    // the anchor go to it and keep it open (a middle-click paste in the field).
    MouseArea {
        anchors.fill: parent
        enabled: pop.shown
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
            const a = pop.anchor;
            const p = a ? a.mapFromItem(pop, mouse.x, mouse.y) : null;
            const onAnchor = !!(p && a.contains(p));
            if (onAnchor && mouse.button !== Qt.LeftButton) {
                mouse.accepted = false;
                return;
            }
            mouse.accepted = onAnchor;
            pop.close();
        }
    }

    FocusScope {
        id: holder

        width: childrenRect.width
        height: childrenRect.height
        opacity: pop.shown ? 1 : 0
        scale: pop.shown || Theme.reducedMotion ? 1 : 0.96
        transformOrigin: pop.align === "right" ? Item.TopRight : Item.TopLeft
        Keys.onEscapePressed: pop.close()
        onChildrenRectChanged: pop.place()

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }
}
