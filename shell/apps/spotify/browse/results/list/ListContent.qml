pragma ComponentBehavior: Bound

// The scrolling content of the result pane: the highlight and the pool of recycled row slots.
import QtQuick
import qs.apps.spotify.browse.results

Item {
    id: content

    required property ResultList pane
    required property bool lifted
    readonly property alias repeater: repeater

    width: pane.width
    height: pane.total
    visible: !pane.loading && pane.error === ""

    ListHighlight {
        pane: content.pane
        lifted: content.lifted
    }

    Repeater {
        id: repeater

        model: content.pane.poolSize

        delegate: ListSlot {
            list: content.pane
        }
    }
}
