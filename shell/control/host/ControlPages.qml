pragma ComponentBehavior: Bound

// The Control center's pages: the map of page names to components, and one slot per page that loads it while it is on screen.
import QtQuick

Item {
    id: pages

    required property var view
    readonly property alias map: pageMap.map

    ControlPageMap {
        id: pageMap

        view: pages.view
    }

    Repeater {
        model: Object.keys(pageMap.map)

        delegate: ControlPageSlot {
            owner: pages.view
        }
    }
}
