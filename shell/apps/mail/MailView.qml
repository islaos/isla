// Isla's mail app: the island grown to 1040x680 with the boxes, the conversation list, the reader with its reply composer, Gmail's keys and toasts with Undo.
import QtQuick
import Quickshell
import qs.apps.mail.view
import qs.pill
import qs.services.state

// Opened through IslaState.openMail (IPC openMail and toggleMail,
// Super+Shift+M, Home, a notification's Open); the request it carries
// ({account, box, category, query, thread}) is read on show. Everything
// it shows comes from MailStore; MailState holds the cursor, the open
// conversation and the draft.
Activity {
    id: activity

    required property ShellScreen output
    // The monitor's name and size, kept as they were once it goes away.
    readonly property string outputName: output ? output.name : outputName
    readonly property int outputWidth: output ? output.width : outputWidth
    readonly property int outputHeight: output ? output.height : outputHeight

    readonly property int baseWidth: 1040
    readonly property int baseHeight: 680
    // The calendar's rule: the monitor's height (never below 0.85), still fitting it under the interface size.
    property real factor: Math.min(Math.max(0.85, outputHeight / 1440), outputWidth * 0.9 / Theme.ui / baseWidth, outputHeight * 0.85 / Theme.ui / baseHeight)

    readonly property MailState mail: MailState {
        onKeysRequested: activity.refocus()
        onNoticed: text => toast.show(text, "", null)
    }
    readonly property MailKeys keys: MailKeys {
        mail: activity.mail
        typing: activity.typing
        // z: the toast's Undo, which then leaves like a click on it.
        undo: toast.liveAction ? () => {
            const act = toast.liveAction;
            toast.hide();
            act();
        } : null
        copy: () => frame.reader.copySelection()
        onCloseWanted: IslaState.closeMail()
    }
    // A text field has the keyboard: shortcuts stay off.
    readonly property var focusItem: scope.Window.activeFocusItem
    readonly property bool typing: {
        const item = focusItem;
        return !!item && item.cursorPosition !== undefined && item.readOnly !== true;
    }

    name: "mail" // i18n: not text
    priority: 95
    keyboard: true
    canKeepOpen: true
    radius: 28
    wanted: IslaState.mailScreen === outputName
    implicitWidth: Math.round(baseWidth * factor)
    implicitHeight: Math.round(baseHeight * factor)
    onDismissRequested: IslaState.closeMail()

    onShownChanged: {
        if (!shown)
            return;
        MailStore.start();
        takeRequest();
        refocus();
    }

    // IslaState.mailRequest: {account, box, category, query, thread}, read once.
    function takeRequest() {
        const r = IslaState.mailRequest;
        if (!shown || !r || IslaState.mailScreen !== outputName)
            return;
        IslaState.mailRequest = null;
        if (r.account && r.account !== MailStore.account)
            MailStore.account = r.account;
        if (r.query)
            mail.triage.search(r.query);
        else if (r.box)
            mail.triage.goBox(r.box, r.category || "");
        if (r.thread)
            mail.open(r.thread);
    }

    function refocus() {
        Qt.callLater(() => {
            if (activity.shown)
                sink.forceActiveFocus();
        });
    }

    Connections {
        target: IslaState

        function onMailRequestChanged() {
            activity.takeRequest();
        }
    }
    Connections {
        target: MailStore

        function onToast(text, undo) {
            toast.show(text, undo ? qsTrId("mail.mailView.undo") : "", undo);
        }
        function onSent() {
            toast.show(qsTrId("mail.mailView.messageSent"), "", null);
        }
        function onThreadChanged() {
            activity.mail.replies.threadLoaded();
        }
    }

    // Holds the keyboard for the app; text fields inside pass on what they do not use.
    FocusScope {
        id: scope

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => event.accepted = activity.keys.handleKey(event)

        // Takes the keyboard back from a text field: its keys reach the scope's handler.
        Item {
            id: sink

            focus: true
        }

        MailFrame {
            id: frame

            x: 12
            y: 8
            width: parent.width - 24
            height: parent.height - y - 8
            shown: activity.shown
            mail: activity.mail
            screenName: activity.outputName
            goPending: activity.keys.goPending
        }

        MailToast {
            id: toast

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 54
        }
    }
}
