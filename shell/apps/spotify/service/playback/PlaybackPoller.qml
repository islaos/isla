// Polls /me/player: every 2 s while a view is shown, shortly after a command, and when the track should have ended.
import QtQuick
import Quickshell

Scope {
    id: root

    required property var playback

    property bool _inFlight: false

    function refetch() {
        refetchTimer.restart();
    }

    function fetchState() {
        const api = playback.api;
        if (!playback.ready || _inFlight || Date.now() < api.backoffUntil)
            return;
        _inFlight = true;
        api.request("GET", "/me/player", { // i18n: not text
            query: {
                additional_types: "episode"
            }
        }, (status, body) => {
            root._inFlight = false;
            if (status === 204 || (status === 200 && !body))
                root.playback.applyState(null);
            else if (status === 200)
                root.playback.applyState(body);
        });
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.playback.active && root.playback.ready
        onTriggered: root.fetchState()
    }

    Timer {
        id: refetchTimer

        interval: 450
        onTriggered: root.fetchState()
    }

    // Asks for the next track's state as soon as the current one should
    // have ended (once per state). Offline the clock stops at the last
    // known position; the next answer pins it again.
    Connections {
        target: root.playback.clock
        ignoreUnknownSignals: true

        function onEnded() {
            root.refetch();
        }
    }
}
