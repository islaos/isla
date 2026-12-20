pragma ComponentBehavior: Bound

// The Settings app's scrolling page area: the section's page stage under a fade mask, with edge scrolling and follow-the-focus.
import QtQuick
import QtQuick.Effects
import qs.apps.settings.host
import qs.ui.scroll

Flickable {
    id: flick

    required property var pages
    required property string section
    required property bool shown
    // The area the edge scroll watches, and the mask the fade is cut with.
    required property Item edge
    required property Item mask
    readonly property var pageItem: stage.pageItem

    // Scrolls `item` (a focused control inside the page) into view.
    function follow(item) {
        let up = item;
        while (up && up !== flick.contentItem)
            up = up.parent;
        if (!up)
            return;
        const top = item.mapToItem(flick.contentItem, 0, 0).y - 12;
        const bottom = top + item.height + 24;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = Math.min(flick.contentHeight - flick.height, bottom - flick.height);
    }

    contentWidth: width
    contentHeight: stage.y + stage.implicitHeight + 24
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    clip: true
    layer.enabled: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: flick.mask
    }

    PageStage {
        id: stage

        y: 12
        width: flick.width
        pages: flick.pages
        section: flick.section
        shown: flick.shown
    }

    EdgeScroll {
        edge: flick.edge
    }
}
