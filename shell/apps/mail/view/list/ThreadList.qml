pragma ComponentBehavior: Bound

// The conversation list: rows kept in place across refreshes (list-sync.js), the cursor kept in view, the next page loaded near the end.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import qs.services.system
import qs.ui.scroll
import "list-sync.js" as Sync

ListView {
    id: list

    // The view's MailState.
    required property var mail
    property bool wide: false
    readonly property var byId: {
        const map = {};
        for (const t of MailStore.threads || [])
            map[t.id] = t;
        return map;
    }

    function syncRows() {
        Sync.sync(rows, (MailStore.threads || []).map(t => t.id));
        nearEnd();
    }

    function nearEnd() {
        if (MailStore.more && !MailStore.loading && count > 0 && contentHeight - contentY - height < 400)
            MailStore.loadMore();
    }

    clip: true
    spacing: 2
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: false
    currentIndex: mail.cursorIndex
    model: ListModel {
        id: rows
    }

    onContentYChanged: nearEnd()
    onCurrentIndexChanged: if (currentIndex >= 0)
        positionViewAtIndex(currentIndex, ListView.Contain)
    Component.onCompleted: syncRows()

    EdgeScroll {}

    Connections {
        target: MailStore

        function onThreadsChanged() {
            list.syncRows();
        }
        function onViewChanged() {
            list.positionViewAtBeginning();
        }
    }

    delegate: ThreadRow {
        required property string tid
        required property int index

        width: list.width
        thread: list.byId[tid] || ({
                id: tid,
                people: [],
                subject: ""
            })
        now: Clock.now
        wide: list.wide
        cursor: list.mail.cursorId === tid
        open: list.mail.openId === tid
        onClicked: list.mail.open(tid)
    }

    footer: Item {
        width: list.width
        height: MailStore.more ? 80 : 12

        Skeleton {
            width: parent.width
            visible: MailStore.more
            rows: 1
            rowHeight: list.wide ? 44 : 76
        }
    }

    add: Transition {
        enabled: !Theme.reducedMotion
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: 180
        }
    }
    remove: Transition {
        enabled: !Theme.reducedMotion
        NumberAnimation {
            property: "opacity"
            to: 0
            duration: 160
        }
    }
    displaced: Transition {
        enabled: !Theme.reducedMotion
        NumberAnimation {
            property: "y"
            duration: 220
            easing.type: Easing.OutCubic
        }
    }
}
