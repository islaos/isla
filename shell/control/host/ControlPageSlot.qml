pragma ComponentBehavior: Bound

// One page's slot in the Control center: loads the page while it is live (and for its reveal out), and hands its size to the view.
import QtQuick
import qs.control

// `owner` is the ControlView; `modelData` is the page's name in its pages. The page leaving
// lingers for 160 ms; a page only on screen exists. While live it writes
// the view's pageItem, pageHeight and pageWidth.
Loader {
    id: slot

    required property var owner
    required property string modelData
    readonly property bool live: owner.shown && owner.page === modelData
    property bool lingering: false

    width: owner.width
    height: owner.height
    active: live || lingering
    sourceComponent: owner.pages[modelData]
    onLiveChanged: {
        lingering = !live;
        if (!live)
            linger.restart();
    }
    onLoaded: item.shown = Qt.binding(() => slot.live)

    Binding {
        when: slot.live && slot.item !== null
        target: slot.owner
        property: "pageItem"
        value: slot.item
    }
    Binding {
        when: slot.live && slot.item !== null
        target: slot.owner
        property: "pageHeight"
        value: (slot.item as Item)?.implicitHeight ?? 120
    }
    // Left as it is when the page goes: two pages of the same width
    // would otherwise have the leaving one restore the width it
    // found (420) over the one the arriving page just wrote.
    Binding {
        when: slot.live && slot.item !== null
        target: slot.owner
        property: "pageWidth"
        value: (slot.item as ControlPage)?.cardWidth ?? 420
        restoreMode: Binding.RestoreNone
    }

    Timer {
        id: linger

        interval: 160
        onTriggered: slot.lingering = false
    }
}
