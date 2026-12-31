// The queue and devices area for Spotify.qml: Isla's queue, the Connect devices and the "Signed in as" greeting.
import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.apps.spotify.service.playback
import qs.apps.spotify.service.auth

Scope {
    id: area

    required property SpotifyAuth auth
    required property SpotifyLibrary library
    required property PlayerCommands commands

    readonly property QueueStore queue: queueStore
    readonly property DeviceList devices: deviceList

    // "Signed in as X" once sign-in finishes and the account is known; the
    // library sees `ready` a moment after the auth state, so ask it again.
    function greet() {
        if (!auth.justSignedIn)
            return;
        if (library.me === null) {
            Qt.callLater(library.fetchMe);
            return;
        }
        auth.justSignedIn = false;
        commands.say(qsTrId("spotify.queueDevices.signedInAs").arg(library.me.name), "ok", "check", 2600);
    }

    Connections {
        target: area.auth

        function onJustSignedInChanged() {
            area.greet();
        }
    }

    Connections {
        target: area.library

        function onMeChanged() {
            area.greet();
        }
    }

    QueueStore {
        id: queueStore

        api: area.commands.api
        playback: area.commands.playback
        commands: area.commands
        mock: area.auth.mock
        ready: area.auth.ready
    }

    // Refreshes when the account is ready, when playback moves, and on
    // refresh() (the drawer opening, and every 2 s while it is open).
    DeviceList {
        id: deviceList

        api: area.commands.api
        commands: area.commands
        playback: area.commands.playback
        active: area.auth.ready
    }
}
