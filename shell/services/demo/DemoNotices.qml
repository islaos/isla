pragma Singleton
pragma ComponentBehavior: Bound

// Demo mode's notifications: fakes for recordings (shown through Do Not Disturb, replies never sent) and what real ones read as while it is on.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state
import "fakes.js" as Fakes

// A fake goes through notify-send to the island's own server like any
// other, marked with the x-isla-demo hint: NotificationCenter presents it
// even in Do Not Disturb or demo mode, holds every real one back while
// demo mode is on, and answers every Reply with a fake "Sent". Senders get
// an initials picture written under $XDG_RUNTIME_DIR/isla-demo, nothing
// that outlives the session; a click opens the app the fake names.
Singleton {
    id: root

    // Fakes sent so far by kind, so each kind walks its own list.
    property var counts: ({})
    // Replies waiting for their fake "Sent".
    property var replies: []
    readonly property string pictureDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/isla-demo" // i18n: not text

    function isFake(n) {
        return n !== null && n.hints["x-isla-demo"] === true;
    }

    // A real notification while demo mode is on: its words stay hidden.
    function masks(n) {
        return Demo.active && n !== null && !isFake(n);
    }

    function summary(n) {
        return masks(n) ? n.appName || qsTrId("demo.demoNotices.notification") : n.summary || n.appName;
    }

    function body(n) {
        return masks(n) ? qsTrId("demo.demoNotices.newMessage") : n.body;
    }

    // A fake's words: a name as it is, a sentence as a function so it follows the language.
    function text(words) {
        return typeof words === "function" ? words() : words;
    }

    // Sends the next fake of `kind` (fakes.js); false for an unknown kind.
    function send(kind) {
        const list = Fakes.notices[kind];
        if (!list)
            return false;
        const i = counts[kind] || 0;
        counts[kind] = i + 1;
        const f = list[i % list.length];
        const args = ["notify-send", "--app-name=" + f.app, "--hint=boolean:x-isla-demo:true", "--action=default=Open"];
        if (f.entry)
            args.push("--hint=string:desktop-entry:" + f.entry);
        if (f.reply)
            args.push("--hint=string:x-isla-reply:demo");
        const path = `${pictureDir}/${f.face}-${f.hue.replace("#", "")}.svg`; // i18n: not text
        if (f.face)
            args.push("--hint=string:image-path:file://" + path);
        const svg = f.face ? Fakes.faceSvg(f.face, f.hue, Theme.font) : "";
        sender.createObject(root, {
            opens: f.opens,
            command: ["sh", "-c", "[ -z \"$2\" ] || { mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\"; }; shift 2; exec \"$@\"", "sh", path, svg].concat(args, ["--", text(f.summary), text(f.body)]) // i18n: not text
        });
        return true;
    }

    // A reply in demo mode: "Sent" after a moment, nothing leaves.
    function fakeReply(done) {
        replies = replies.concat([done]);
        replyTimer.restart();
    }

    function open(app) {
        if (IslaState.webApps.includes(app))
            IslaState.openWebApp(app);
        else if (app === "calendar")
            IslaState.openCalendar("", null);
    }

    Timer {
        id: replyTimer

        interval: 700
        onTriggered: {
            const done = root.replies;
            root.replies = [];
            for (const d of done)
                d(true);
        }
    }

    // notify-send prints the action a click invoked, then exits once the
    // notification closes.
    Component {
        id: sender

        Process {
            id: proc

            property string opens

            Component.onCompleted: proc.running = true
            stdout: StdioCollector {
                id: out

                onStreamFinished: {
                    if (out.text.trim() === "default")
                        root.open(proc.opens);
                    proc.destroy();
                }
            }
        }
    }
}
