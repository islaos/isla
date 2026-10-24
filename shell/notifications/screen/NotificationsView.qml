pragma ComponentBehavior: Bound

// The notifications screen activity: Pending, then today's history, mark all read and Clear history (asked first), the cleared note, and a back chevron to the panel.
import QtQuick
import qs.control.parts
import qs.notifications
import qs.pill
import qs.services.island
import qs.services.state
import qs.ui

// Gestures SPEC 2.2 (mock `x_pending`): 420 wide, radius 34, padding 14
// 12 12, sections 10 apart. Opened from the panel's Notifications header
// or the Control center's Do not disturb chevron, the head has a chevron
// back there (DeckPanel's backLabel); from the Pending glance or
// the quick actions it has none. Up to four Pending (the rest counted
// on the foot), then up to three of today's others, then Mark all as
// read and Clear history, which asks first in a bar (HANDOFF "Slice
// 15"); with nothing left, the cleared note. A click on a row opens it
// and closes the island; Reply answers in place (the activity always
// holds the keyboard); Esc puts the question away first.
Activity {
    id: view

    required property var deck
    required property string screenName

    // The view the deck showed before this one opened, whether the head
    // goes back to the panel or the Control center, and its words.
    property string lastView: ""
    property bool fromPanel: false
    property string backLabel: "Back to panel"
    // The notification whose row shows its ReplyField.
    property var replying: null
    property var now: new Date()
    // Clear history asked, waiting for the bar's answer.
    property bool confirming: false

    readonly property var pending: Pending.items
    readonly property var today: NotificationCenter.history.filter(n => NotificationCenter.arrivedAt(n).toDateString() === now.toDateString())
    readonly property var pendingShown: pending.slice(0, 4)
    readonly property var older: today.filter(n => !pending.includes(n)).slice(0, fromPanel ? 3 : 2)
    readonly property int more: pending.length - pendingShown.length
    readonly property bool cleared: NotificationCenter.history.length === 0 && pending.length === 0

    function subLine() {
        if (cleared)
            return "All read";
        const p = pending.length;
        return (p === 0 ? "nothing pending" : p + " pending") + ", " + today.length + " today";
    }

    function clearAll() {
        confirming = false;
        NotificationCenter.clearHistory();
    }

    function pressEscape() {
        if (confirming)
            confirming = false;
        else
            deck.pressEscape();
    }

    function openRow(n) {
        Pending.remove(n);
        NotificationCenter.open(n);
        deck.close("action");
    }

    function closeReply(n) {
        if (replying === n)
            replying = null;
        keys.forceActiveFocus();
    }

    // The head's chevron: back where it came from (the deck's own back
    // when it opened from a view, else the panel it sat over).
    function goBack() {
        if (deck.fromPanel)
            deck.close("card");
        else
            deck.openScreen("panel");
    }

    name: "notifications"
    priority: 50
    wanted: deck.openView === "notifications"
    keyboard: true
    radius: 34
    implicitWidth: 420
    implicitHeight: 14 + column.implicitHeight + 12
    onDismissRequested: deck.close("outside")
    onShownChanged: {
        replying = null;
        confirming = false;
        now = new Date();
        if (shown)
            keys.forceActiveFocus();
    }
    Component.onCompleted: lastView = deck.openView

    Connections {
        target: view.deck

        function onOpenViewChanged() {
            if (view.deck.openView === "notifications") {
                view.fromPanel = view.deck.fromPanel || view.lastView === "panel";
                view.backLabel = view.deck.fromPanel ? view.deck.hub.backLabel : "Back to panel";
            }
            view.lastView = view.deck.openView;
        }
    }

    Timer {
        running: view.shown
        repeat: true
        interval: 30000
        onTriggered: view.now = new Date()
    }

    // A plain Item, not a FocusScope: focusing it must not hand the keys
    // back to a ReplyField that just closed. Esc from a row bubbles here.
    Item {
        id: keys

        anchors.fill: parent
        Keys.onEscapePressed: view.pressEscape()

        Column {
            id: column

            x: 12
            y: 14
            width: parent.width - 24
            spacing: 10

            Reveal {
                shown: view.shown
                delay: 60
                width: parent.width
                height: head.implicitHeight
                transformOrigin: Item.Left

                ScreenHead {
                    id: head

                    width: parent.width
                    glyph: String.fromCodePoint(0xF1296)
                    title: "Notifications"
                    sub: view.subLine()
                    back: view.fromPanel
                    backLabel: view.backLabel
                    onBackRequested: view.goBack()
                }
            }

            ScreenSection {
                shown: view.shown && !view.cleared
                delay: 90
                text: "Pending"
            }

            Reveal {
                shown: view.shown && view.cleared
                delay: 100
                fromScale: 0.97
                width: parent.width
                height: clearedNote.implicitHeight

                ClearedNote {
                    id: clearedNote

                    width: parent.width
                }
            }

            Reveal {
                shown: view.shown && !view.cleared
                delay: 100
                fromScale: 0.97
                width: parent.width
                height: pendingList.implicitHeight

                NoticeList {
                    id: pendingList

                    width: parent.width
                    model: view.pendingShown
                    now: view.now
                    replying: view.replying
                    empty: "All read"
                    onOpenRequested: n => view.openRow(n)
                    onReplyRequested: n => view.replying = n
                    onReplyClosed: n => view.closeReply(n)
                }
            }

            ScreenSection {
                shown: view.shown && view.older.length > 0
                delay: 130
                text: "Earlier"
            }

            Reveal {
                shown: view.shown && view.older.length > 0
                delay: 140
                fromScale: 0.97
                width: parent.width
                height: olderList.implicitHeight

                NoticeList {
                    id: olderList

                    width: parent.width
                    model: view.older
                    now: view.now
                    faded: true
                    replying: view.replying
                    onOpenRequested: n => view.openRow(n)
                    onReplyRequested: n => view.replying = n
                    onReplyClosed: n => view.closeReply(n)
                }
            }

            Reveal {
                shown: view.shown && !view.cleared
                delay: 170
                fromScale: 0.97
                width: parent.width
                height: view.confirming ? bar.implicitHeight : 40

                Row {
                    width: parent.width
                    height: 40
                    spacing: 8
                    visible: !view.confirming

                    MarkAllRead {
                        width: parent.width - clear.width - 8
                        height: 40
                        available: view.pending.length > 0
                        more: view.more
                        onClicked: Pending.clear()
                    }

                    PillButton {
                        id: clear

                        anchors.verticalCenter: parent.verticalCenter
                        glyph: Theme.glyph.clearAll
                        text: "Clear history"
                        onClicked: view.confirming = true
                    }
                }

                ClearBar {
                    id: bar

                    width: parent.width
                    visible: view.confirming
                    count: NotificationCenter.history.length
                    pending: view.pending.length > 0
                    onCancelled: view.confirming = false
                    onConfirmed: view.clearAll()
                }
            }
        }
    }
}
