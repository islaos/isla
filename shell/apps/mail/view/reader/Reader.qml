pragma ComponentBehavior: Bound

// The reader: the action bar, the conversation (subject, messages, older ones folded), Reply buttons at its end and the reply composer docked under it.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.compose
import qs.apps.mail.view.kit
import qs.apps.mail.view.reader.message
import qs.services.state
import qs.services.system
import qs.ui.scroll
import "../kit/glyphs.js" as G
import "../list/list-sync.js" as Sync

Item {
    id: reader

    // The view's MailState.
    required property var mail
    readonly property var loaded: mail.loaded
    readonly property var messages: mail.messages
    // The messages by id: a reload with the same ids (marked read, a server
    // change) updates the delegates in place instead of re-creating them
    // and their web views.
    readonly property var byId: {
        const map = {};
        for (const m of messages)
            map[m.id] = m;
        return map;
    }
    readonly property string kind: loaded ? "thread" : MailStore.threadLoading ? "loading" : "failed"
    // Which messages are open (ReaderExpansion).
    readonly property var expanded: opening.open
    // An off-the-record web profile for HTML bodies (ReaderProfile).
    readonly property var webProfile: profiles.get

    signal noticed(string text)

    function copySelection() {
        messageList.copySelection();
    }

    onLoadedChanged: if (opening.reset(loaded))
        flick.contentY = 0
    onMessagesChanged: Sync.sync(rows, messages.map(m => m.id))

    ListModel {
        id: rows
    }

    // A new draft: the conversation's end shows above the composer.
    Connections {
        target: reader.mail

        function onComposerFocusRequested() {
            Qt.callLater(() => flick.contentY = Math.max(0, flick.contentHeight - flick.height));
        }
    }

    ReaderExpansion {
        id: opening
    }

    ReaderProfile {
        id: profiles
    }

    ActionBar {
        id: bar

        x: 8
        width: parent.width - 16
        mail: reader.mail
    }

    Flickable {
        id: flick

        anchors.top: bar.bottom
        anchors.topMargin: 6
        anchors.bottom: composer.top
        x: 20
        width: parent.width - 34
        visible: reader.kind === "thread"
        contentHeight: column.implicitHeight + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column

            width: flick.width
            spacing: 12

            ReaderHead {
                width: column.width
                thread: reader.loaded ? reader.loaded.thread : ({})
                count: reader.messages.length
            }
            MessageList {
                id: messageList

                width: column.width
                mail: reader.mail
                rows: rows
                byId: reader.byId
                expanded: reader.expanded
                flick: flick
                profile: reader.webProfile
                onToggled: id => opening.toggle(id)
                onNoticed: text => reader.noticed(text)
            }
            ReplyButtons {
                visible: !reader.mail.draft
                mail: reader.mail
            }
        }

        EdgeScroll {}
    }

    Loader {
        id: composer

        anchors.bottom: parent.bottom
        x: 10
        width: parent.width - 20
        height: (item as Item) ? Math.min((item as Item).implicitHeight, reader.height * 0.62) : 0
        active: reader.mail.draft !== null && reader.kind === "thread"
        sourceComponent: Composer {
            mail: reader.mail
        }
    }

    Skeleton {
        anchors.top: bar.bottom
        anchors.topMargin: 12
        x: 8
        width: parent.width - 16
        visible: reader.kind === "loading"
        rows: 3
        rowHeight: 76
    }

    ReaderFailed {
        anchors.top: bar.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        visible: reader.kind === "failed"
        mail: reader.mail
    }
}
