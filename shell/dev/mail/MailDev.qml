// Dev IPC for Mail (isladevmail): a fake new message, a forced account state, a raw fake-helper request, and the store as JSON.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.mail
import qs.services.state

// `qs ipc call isladevmail <fn> ...` (ISLA_DEV=1, the fake helper,
// ISLA_MAIL_FAKE=1). Replies print in the log as "isladevmail <cmd> ...".
//   fakeArrive(json)        {account, from: {name, email}, subject, text,
//                           category}: an Inbox message through the
//                           notification rules, as a real one (a banner
//                           only when they let it through)
//   fakeState(account, s)   reauth, mailOff, offline or ok
//   request(cmd, json)      any request, MailStore.devRequest
//   call(fn, a, b)          MailStore.<fn>(a, b): open, act ("archive",
//                           "<id>,<id>"), show; b "" is dropped
//   undo()                  presses the last toast's Undo
//   dump()                  accounts, the account, view, rows, open thread,
//                           watched unread and the notification settings
Scope {
    id: dev

    property var lastUndo: null

    Connections {
        target: MailStore

        function onToast(text, undo) {
            dev.lastUndo = undo;
            console.log("isladevmail toast", text);
        }
    }

    function send(cmd, args) {
        MailStore.devRequest(cmd, args, (ok, r) => console.log("isladevmail", cmd, ok, JSON.stringify(r)));
        return "sent";
    }

    IpcHandler {
        target: "isladevmail"

        function fakeArrive(json: string): string {
            return dev.send("fakeArrive", JSON.parse(json));
        }

        function fakeState(account: string, state: string): string {
            return dev.send("fakeState", {
                account: account,
                state: state
            });
        }

        function request(cmd: string, json: string): string {
            return dev.send(cmd, json ? JSON.parse(json) : {});
        }

        function call(fn: string, a: string, b: string): string {
            if (fn === "act")
                MailStore.act(a, b.split(","));
            else
                MailStore[fn](...[a, b].filter(x => x !== ""));
            return "ok";
        }

        function undo(): string {
            if (!dev.lastUndo)
                return "no undo";
            dev.lastUndo();
            dev.lastUndo = null;
            return "ok";
        }

        function dump(): string {
            const s = MailStore;
            return JSON.stringify({
                available: s.available,
                fake: s.fake,
                accounts: s.accounts.map(a => a.id + " " + a.email + " " + a.state),
                account: s.account,
                view: s.view,
                boxes: s.boxes.map(b => b.id + " " + b.name + " " + b.unread),
                threads: s.threads.length,
                first: s.threads.slice(0, 3).map(t => (t.unread ? "* " : "") + t.subject),
                open: s.thread ? s.thread.thread.subject + (s.thread.thread.unread ? " (unread)" : "") : null,
                watchedUnread: s.watchedUnread,
                homeBadge: IslaState.mailUnread,
                screen: IslaState.mailScreen,
                request: IslaState.mailRequest,
                notify: s.notifySettings
            }, null, 1);
        }
    }
}
