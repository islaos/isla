pragma ComponentBehavior: Bound

// The reader: the action bar, the conversation (subject, messages, older ones folded), Reply buttons at its end and the reply composer docked under it.
import QtQuick
import QtWebEngine
import qs.apps.mail
import qs.apps.mail.view.compose
import qs.apps.mail.view.kit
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
    // Message id: open. Set once per conversation (the last and the unread ones), then by clicks.
    property var expanded: ({})
    property string expandedFor: ""
    // An off-the-record web profile for HTML bodies, made with the first
    // one; kept in a closure, so the bindings that ask for it never depend
    // on (and loop through) a property it writes.
    readonly property var webProfile: {
        let made = null;
        return () => {
            if (made === null)
                made = (prototype.createObject(reader) as WebEngineProfilePrototype).instance();
            return made;
        };
    }

    signal noticed(string text)

    function resetExpanded() {
        if (!loaded || expandedFor === loaded.thread.id)
            return;
        const map = {};
        const list = loaded.messages || [];
        list.forEach((m, i) => map[m.id] = i === list.length - 1 || !!m.unread);
        expanded = map;
        expandedFor = loaded.thread.id;
        flick.contentY = 0;
    }

    function toggle(id) {
        const map = Object.assign({}, expanded);
        map[id] = !map[id];
        expanded = map;
    }

    function copySelection() {
        for (let i = 0; i < messageList.count; i++) {
            const it = messageList.itemAt(i) as MessageItem;
            if (it)
                it.copy();
        }
    }

    onLoadedChanged: resetExpanded()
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

    Component {
        id: prototype

        // No storage name: off the record, nothing written to disk.
        WebEngineProfilePrototype {}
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
            Column {
                width: column.width

                Repeater {
                    id: messageList

                    model: rows

                    MessageItem {
                        required property string tid

                        width: column.width
                        message: reader.byId[tid] || ({
                                id: tid
                            })
                        now: Clock.now
                        expanded: !!reader.expanded[tid]
                        imagesShown: reader.mail.imagesFor === reader.mail.openId
                        flick: flick
                        profile: reader.webProfile
                        onToggled: reader.toggle(tid)
                        onImagesWanted: {
                            reader.mail.imagesFor = reader.mail.openId;
                            MailStore.showImages();
                        }
                        onLinkOpened: url => reader.mail.openLink(url)
                        onNoticed: text => reader.noticed(text)
                    }
                }
            }
            Row {
                visible: !reader.mail.draft
                spacing: 8
                topPadding: 4

                PillButton {
                    glyph: G.reply
                    text: "Reply"
                    key: "R"
                    onClicked: reader.mail.reply("reply")
                }
                PillButton {
                    glyph: G.replyAll
                    text: "Reply all"
                    key: "A"
                    onClicked: reader.mail.reply("replyAll")
                }
                PillButton {
                    glyph: G.forward
                    text: "Forward"
                    key: "F"
                    onClicked: reader.mail.reply("forward")
                }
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

    EmptyState {
        anchors.top: bar.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        visible: reader.kind === "failed"
        warn: true
        glyph: G.alert
        title: "Couldn't open this conversation"
        text: "It may have moved, or Gmail didn't answer."
        action: "Try again"
        onActivated: {
            const id = reader.mail.openId;
            reader.mail.openId = "";
            reader.mail.open(id);
        }
    }
}
