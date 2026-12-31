// Spotify sign-in helper processes: login (PKCE), token refresh and logout, run through setup/spotify_auth.py.
import QtQuick
import Quickshell
import Quickshell.Io
import "helper-text.js" as Helper

Scope {
    id: root

    required property var owner

    property alias loginProc: loginP
    property alias refreshProc: refreshP
    property alias logoutProc: logoutP
    property var _refreshWaiters: []

    // ISLA_SPOTIFY_NO_REFRESH=1 (the sandbox with a copied token) never
    // refreshes: Spotify rotates the refresh token on use and revokes the old
    // one, which would sign the copy's source out. Expiry signs out instead.
    readonly property bool noRefresh: Quickshell.env("ISLA_SPOTIFY_NO_REFRESH") === "1" // i18n: not text

    function refreshToken(ok, fail) {
        if (noRefresh) {
            // Later, like the helper's answer: callers run inside bindings.
            Qt.callLater(() => {
                root.owner.expire("access token expired and ISLA_SPOTIFY_NO_REFRESH=1"); // i18n: not text
                fail(qsTrId("spotify.authProcs.spotifySignInEnded"));
            });
            return;
        }
        _refreshWaiters.push({
            ok: ok,
            fail: fail
        });
        if (!refreshP.running) {
            refreshP.lastError = "";
            refreshP.lastMessage = "";
            refreshP.running = true;
        }
    }

    function refreshed(code) {
        root.owner.reloadToken();
        const waiters = _refreshWaiters;
        _refreshWaiters = [];
        if (code === 0 && root.owner.token) {
            waiters.forEach(w => w.ok());
            return;
        }
        const message = refreshP.lastMessage || qsTrId("spotify.authProcs.couldntRefreshTheSpotifySign");
        // A revoked or unknown grant can't recover: sign out cleanly.
        if (code === 2)
            root.owner.expire(message);
        waiters.forEach(w => w.fail(message));
    }

    Process {
        id: loginP

        command: ["python3", root.owner.helper, "login", "--client-id", root.owner.clientId, "--port", String(root.owner.redirectPort), "--token-file", root.owner.tokenPath]
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (msg.event === "url") {
                    root.owner.authUrl = msg.url;
                    Qt.openUrlExternally(msg.url);
                } else if (msg.event === "error") {
                    root.owner.authError = Helper.shown(msg.message);
                }
            }
        }
        onExited: (code, status) => {
            root.owner.reloadToken();
            root.owner.authorizing = false;
            if (code !== 0 && root.owner.authError === "" && root.owner.token === null)
                root.owner.authError = qsTrId("spotify.authProcs.signInStoppedBeforeSpotify");
        }
    }

    Process {
        id: refreshP

        property string lastError: ""
        property string lastMessage: ""

        command: ["python3", root.owner.helper, "refresh", "--client-id", root.owner.clientId, "--token-file", root.owner.tokenPath]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const msg = JSON.parse(line);
                    if (msg.event === "error") {
                        refreshP.lastError = msg.error;
                        refreshP.lastMessage = msg.message;
                    }
                } catch (e) {}
            }
        }
        onExited: (code, status) => root.refreshed(code)
    }

    Process {
        id: logoutP

        command: ["python3", root.owner.helper, "logout", "--token-file", root.owner.tokenPath]
    }
}
