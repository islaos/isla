pragma ComponentBehavior: Bound

// A vertical scroll whose content fades out at the edge it continues past.
import QtQuick
import QtQuick.Effects
import qs.ui.scroll

Flickable {
    id: scroll

    default property alias items: holder.data
    readonly property bool overflows: contentHeight > height + 1

    contentWidth: width
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    layer.enabled: overflows
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: fade
        // Together they use the mask's alpha as it is: a soft fade, not a cut.
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    Item {
        id: holder

        width: scroll.width
        height: scroll.contentHeight
    }

    EdgeScroll {}

    FadeMask {
        id: fade

        parent: scroll
        width: scroll.width
        height: scroll.height
        head: scroll.contentY > 2 ? 28 : 0.01
        foot: scroll.contentHeight - scroll.height - scroll.contentY > 2 ? 34 : 0.01
    }
}
