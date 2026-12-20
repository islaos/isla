pragma Singleton

// Muted apps (Mute {app} for 1 h): their notifications go to the history only.
import Quickshell

Singleton {
    id: root

    // App key to the time its mute ends.
    property var muted: ({})

    function appKey(n) {
        return n.desktopEntry || n.appName || "";
    }

    function isMuted(n) {
        return (muted[appKey(n)] ?? 0) > Date.now();
    }

    // Mute {app} for `ms`: its notifications go to the history only;
    // again lifts it.
    function mute(n, ms) {
        const next = Object.assign({}, muted);
        if (isMuted(n))
            delete next[appKey(n)];
        else
            next[appKey(n)] = Date.now() + ms;
        muted = next;
    }
}
