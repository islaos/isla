// Dev IPC (target isladevnotif): real notifications through the daemon, a fake track peek, fake Pendentes items.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.notifications
import qs.services.island

// Functions (strings and ints only; each returns "ok" or a short state):
// - notify(app, summary, body): notify-send on the session bus, so it goes
//   through NotificationCenter like any app's. app "whatsapp" or "slack"
//   sends as Isla's web app (its desktop entry, so the app mark and icon
//   are real) with a sender picture and a reply target ("dev:<summary>");
//   any other app is a plain notification from that app name.
// - peek(title, artist): a track change on the focused island with that
//   song (a cover from the Spotify mocks), as Media.announce would.
// - pendingFill(n): n fake items (the mock's Ana, #plataforma, PR #482,
//   Atualizações prontas, cycled) added to Pendentes, the first newest,
//   dated like the mock (agora, agora, há 2 min, há 5 min).
// - inboxFill(n): the history cleared, then the mock's four notifications
//   sent through the daemon in order, quiet (x-isla-quiet, so none takes
//   the island) and dated like the mock; the n newest also go to
//   Pendentes. The notifications screen then reads as the mock's.
// - pendingClear(): empties Pendentes.
// - fakeReplier(app): replies to app ("whatsapp"/"slack") succeed at once
//   instead of going through its web page (signed out in the sandbox).
// - state(screen): "temps=<keys> pending=<count> view=<openView>".
Scope {
    id: dev

    readonly property var apps: ({
            whatsapp: "WhatsApp",
            slack: "Slack"
        })
    readonly property var samples: [
        {
            summary: "Ana",
            body: "o deploy passou? queria subir a release antes da daily",
            appName: "WhatsApp",
            desktopEntry: "isla-whatsapp",
            age: 0
        },
        {
            summary: "#plataforma",
            body: "Bruno: build verde no main, staging liberado",
            appName: "Slack",
            desktopEntry: "isla-slack",
            age: 0
        },
        {
            summary: "PR #482 aprovado",
            body: "Diego: pode fazer o merge do retry no webhook",
            appName: "GitHub",
            desktopEntry: "",
            age: 2
        },
        {
            summary: "Atualizações prontas",
            body: "12 pacotes, reinicie quando puder",
            appName: "Sistema",
            desktopEntry: "",
            age: 5
        }
    ]
    property int fakeId: -1
    // inboxFill: how many of the mock's notifications go to Pendentes, and
    // the ids already handled.
    property int inboxPending: 0
    property var inboxSeen: ({})

    // A Spotify mock cover as a file: URL (a picture to the server).
    function cover(name) {
        return Qt.resolvedUrl("../apps/spotify/dev/mock/covers/" + name + "-300.png").toString();
    }

    function backdate(id, minutes) {
        NotificationCenter.arrived = Object.assign({}, NotificationCenter.arrived, {
            [id]: new Date(Date.now() - minutes * 60000)
        });
    }

    function fake(sample) {
        const n = Object.assign({
            id: fakeId--,
            image: "",
            appIcon: "",
            actions: [],
            hints: {},
            urgency: 1,
            tracked: false,
            transient: false,
            resident: false
        }, sample);
        backdate(n.id, sample.age);
        return n;
    }

    // One notify-send line for sample i, marked with its index.
    function inboxLine(i) {
        const s = samples[i];
        const own = s.desktopEntry !== "";
        const args = ["notify-send", "--app-name=" + s.appName, "--hint=boolean:x-isla-quiet:true", "--hint=int:x-isla-dev-inbox:" + i];
        if (own)
            args.push("--hint=string:desktop-entry:" + s.desktopEntry, "--hint=string:x-isla-reply:dev:" + s.summary);
        return args.concat(["--", s.summary, s.body]).map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" ");
    }

    // A notification from inboxFill arrived: dated like the mock (after
    // NotificationCenter stamps it) and, if it is one of the newest, kept.
    function inboxArrived(n) {
        const i = n.hints["x-isla-dev-inbox"];
        if (i === undefined || inboxSeen[n.id])
            return;
        inboxSeen[n.id] = true;
        Qt.callLater(() => dev.backdate(n.id, dev.samples[i].age));
        if (i < inboxPending)
            Pending.add(n);
    }

    Connections {
        target: NotificationCenter

        function onHistoryChanged() {
            for (const n of NotificationCenter.history)
                dev.inboxArrived(n);
        }
    }

    IpcHandler {
        target: "isladevnotif"

        function notify(app: string, summary: string, body: string): string {
            const command = ["notify-send"];
            const name = dev.apps[app];
            if (name)
                command.push("--app-name=" + name, "--hint=string:desktop-entry:isla-" + app, "--hint=string:image-path:" + dev.cover(app === "slack" ? "artist-calangos" : "album-girassol"), "--hint=string:x-isla-reply:dev:" + summary, "--action=default=Open");
            else
                command.push("--app-name=" + app);
            Quickshell.execDetached(command.concat(["--", summary, body]));
            return "ok";
        }

        function peek(title: string, artist: string): string {
            const d = Decks.focused();
            if (!d)
                return "no deck";
            d.temps.peek({
                title: title,
                artist: artist,
                art: dev.cover("album-mare-cheia")
            });
            return d.temps.has("peek") ? "ok" : "skipped";
        }

        function pendingFill(n: int): string {
            for (let i = n - 1; i >= 0; i--)
                Pending.add(dev.fake(dev.samples[i % dev.samples.length]));
            return String(Pending.count);
        }

        // Oldest first, one after the other, so the history reads newest
        // first as the mock's list.
        function inboxFill(n: int): string {
            NotificationCenter.clearHistory();
            dev.inboxPending = n;
            const lines = [];
            for (let i = dev.samples.length - 1; i >= 0; i--)
                lines.push(dev.inboxLine(i));
            Quickshell.execDetached(["sh", "-c", lines.join(" && ")]);
            return "ok";
        }

        function pendingClear(): string {
            Pending.clear();
            return "ok";
        }

        function fakeReplier(app: string): string {
            NotificationCenter.addReplier("isla-" + app, (target, text, done) => done(true));
            return "ok";
        }

        function state(screen: string): string {
            const d = Decks.deck(screen);
            if (!d)
                return "no deck";
            return "temps=" + d.temps.list.map(t => t.key).join(",") + " pending=" + Pending.count + " view=" + d.openView;
        }
    }
}
