pragma Singleton
pragma ComponentBehavior: Bound

// Mail's banners: one per new message the helper let through the notification settings, with Open, Archive and Mark as read.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.mail
import qs.services.state
import "notices.js" as Notices

// The helper decides what notifies (IslaSettings.mailNotify, its
// `newMail` event); this only shows it. Banners go through notify-send to
// the island's own NotificationCenter, so they are real banners (glance,
// history, Do Not Disturb, demo mode hiding them). The action notify-send
// prints comes back here: Open shows the thread in Mail, Archive and Mark
// as read act on it without opening anything.
Singleton {
    id: root

    readonly property string iconDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/mail-icons" // i18n: not text

    // Nothing to arm: banners follow MailStore's `arrived`. Called from
    // shell.qml so the singleton exists from the start.
    function start() {
    }

    function icon() {
        const fill = String(Theme.raised);
        const color = String(Theme.legibleTint(Theme.accent, 3));
        const key = ["mail", color, fill].map(x => x.replace("#", "")).join("-");
        return {
            path: iconDir + "/" + key + ".svg",
            svg: Notices.iconSvg(0xF01EE, color, fill, Theme.iconFont)
        };
    }

    function post(accountId, message) {
        const ic = icon();
        const args = ["notify-send", "--app-name=Mail", "--hint=string:desktop-entry:isla-mail", "--icon=" + ic.path, "--action=default=" + qsTrId("mail.mailNotices.open"), "--action=open=" + qsTrId("mail.mailNotices.open"), "--action=archive=" + qsTrId("mail.mailNotices.archive"), "--action=read=" + qsTrId("mail.mailNotices.markAsRead")]; // i18n: not text
        sender.createObject(root, {
            accountId: accountId,
            threadId: message.thread,
            command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && [ -s \"$1\" ] || printf '%s' \"$2\" > \"$1\"; shift 2; exec \"$@\"", "sh", ic.path, ic.svg].concat(args, ["--", Notices.summary(message), Notices.body(message)]) // i18n: not text
        });
    }

    // A banner's answer (notify-send prints the action's key).
    function act(accountId, threadId, key) {
        if (key === "archive" || key === "read")
            MailStore.actOn(accountId, key, [threadId]);
        else if (key === "default" || key === "open")
            IslaState.openMail("", {
                account: accountId,
                thread: threadId
            });
    }

    Connections {
        target: MailStore

        function onArrived(accountId, message) {
            root.post(accountId, message);
        }
    }

    Component {
        id: sender

        Process {
            id: proc

            property string accountId
            property string threadId

            Component.onCompleted: proc.running = true
            stdout: StdioCollector {
                id: out

                onStreamFinished: {
                    const key = out.text.trim();
                    if (key !== "")
                        root.act(proc.accountId, proc.threadId, key);
                    proc.destroy();
                }
            }
        }
    }
}
