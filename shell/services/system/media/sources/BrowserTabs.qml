pragma Singleton
pragma ComponentBehavior: Bound

// The browser tabs that play, as the Isla Tabs extension (packages/isla-tabs) tells them over a socket.
import QtQuick
import Quickshell
import Quickshell.Io

// MPRIS shows one player per browser and never says which tab it is. Each
// browser profile with the extension holds one connection: it says hello
// with the browser's process id, then its tabs each time they change.
// Titles come from web pages: show them as plain text only.
Singleton {
    id: root

    // [{ pid, id, title, site, playing }]; those not playing are
    // the last tabs that were, after the ones that do.
    readonly property var tabs: links.reduce((all, link) => all.concat(link.tabs), [])
    property var links: []

    // The browser put a tab in front in its window, now titled `title`.
    signal focused(int pid, string title)

    // Asks the browser to show `tab`; focused() follows.
    function focus(tab) {
        const link = links.find(l => l.pid === tab.pid && l.tabs.some(t => t.id === tab.id));
        link?.send({
            type: "focus" // i18n: not text
            ,
            id: tab.id
        });
    }

    SocketServer {
        active: true
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/isla-tabs.sock" // i18n: not text

        handler: Socket {
            id: link

            property int pid: 0
            property var tabs: []

            function send(message) {
                write(JSON.stringify(message) + "\n");
                flush();
            }

            function take(message) {
                if (message.type === "hello")
                    pid = Number(message.pid) || 0;
                else if (message.type === "tabs" && Array.isArray(message.tabs))
                    tabs = message.tabs.map(t => ({
                                pid: link.pid,
                                id: Number(t.id),
                                title: String(t.title ?? ""),
                                site: String(t.site ?? ""),
                                playing: t.playing === true
                            }));
                else if (message.type === "focused")
                    root.focused(pid, String(message.title ?? ""));
            }

            parser: SplitParser {
                onRead: line => {
                    try {
                        link.take(JSON.parse(line));
                    } catch (e) {
                        console.warn("isla-tabs: bad message:", e); // i18n: not text
                    }
                }
            }
            onConnectedChanged: {
                const others = root.links.filter(l => l !== link);
                root.links = connected ? others.concat([link]) : others;
            }
            Component.onCompleted: if (connected && !root.links.includes(link))
                root.links = root.links.concat([link])
            Component.onDestruction: root.links = root.links.filter(l => l !== link)
        }
    }
}
