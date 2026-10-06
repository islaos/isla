pragma ComponentBehavior: Bound

// A web app's replies to its notifications: the island's text sent through the page's reply script, and its outcome.
import QtQuick
import QtWebEngine
import Quickshell
import qs.notifications

// The app's replier for NotificationCenter: a reply to one of its
// notifications (one carrying the x-isla-reply hint, see PageNotifier)
// runs the page's window.__islaReply.send with the target and the text.
// The page answers later, as the console line "isla:reply:<id>:ok" or
// ":fail"; no answer within `timeout` is a failure, and so is a page that
// is gone or has no reply script.
Scope {
    id: root

    property string appId
    property WebEngineView view: null
    readonly property int timeout: 20000

    // Callbacks waiting for the page, by reply id: {done, timer}.
    property var pending: ({})
    property int nextId: 1

    function send(target, text, done) {
        if (view === null) {
            done(false);
            return;
        }
        const id = nextId++;
        const timer = expiry.createObject(root, {
            replyId: id
        });
        pending[id] = {
            done: done,
            timer: timer
        };
        view.runJavaScript(`window.__islaReply ? (window.__islaReply.send(${JSON.stringify(target)}, ${JSON.stringify(text)}, ${id}), true) : false`, started => {
            if (started !== true)
                finish(id, false);
        });
    }

    function finish(id, ok) {
        const entry = pending[id];
        if (!entry)
            return;
        delete pending[id];
        entry.timer.destroy();
        entry.done(ok);
    }

    Component.onCompleted: NotificationCenter.addReplier("isla-" + appId, send)

    Connections {
        target: root.view

        function onJavaScriptConsoleMessage(level, message, line, source) {
            const m = /^isla:reply:(\d+):(ok|fail)$/.exec(message);
            if (m)
                root.finish(Number(m[1]), m[2] === "ok");
        }
    }

    Component {
        id: expiry

        Timer {
            id: timer

            required property int replyId

            interval: root.timeout
            running: true
            onTriggered: root.finish(timer.replyId, false)
        }
    }
}
