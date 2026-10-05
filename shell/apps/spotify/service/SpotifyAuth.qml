// Spotify sign-in: client config and settings files, the token file, and the PKCE helper processes.
import QtQuick
import Quickshell
import Quickshell.Io

// Sign-in is Authorization Code with PKCE through setup/spotify_auth.py,
// which also refreshes tokens and is the only writer of the token file
// (0600). This object reads that file and runs the helper.
Scope {
    id: auth

    required property bool mock
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property string mockAuth: "ready"

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/isla/spotify.json"
    readonly property string tokenPath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla/spotify-token.json"
    readonly property string settingsPath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla/spotify-settings.json"
    readonly property string helper: Quickshell.shellPath("apps/spotify/setup/spotify_auth.py")

    readonly property string clientId: mock ? "mock" : config.client_id.trim()
    readonly property int redirectPort: config.redirect_port
    readonly property string redirectUri: "http://127.0.0.1:" + redirectPort + "/callback"
    // Name of the Spotify Connect device to wake when nothing is active.
    readonly property string deviceName: config.device_name
    // When on, starting playback from Isla pulls it onto the Isla device
    // (spotifyd) even if another device (TV, phone, the official app) was
    // active. Pausing, skipping and seeking never move playback.
    readonly property bool playHere: settings.play_here

    property var token: null
    property bool authorizing: false
    property string authError: ""
    property string authUrl: ""

    readonly property string authState: mock ? mockAuth
        : clientId === "" ? "unconfigured"
        : authorizing ? "authorizing"
        : token && token.refresh_token ? "ready" : "signedOut"
    readonly property bool ready: authState === "ready"

    property var _refreshWaiters: []

    function login() {
        if (mock) {
            mockAuth = "authorizing";
            return;
        }
        if (clientId === "" || loginProc.running)
            return;
        authError = "";
        authUrl = "";
        authorizing = true;
        loginProc.running = true;
    }

    function cancelLogin() {
        if (mock) {
            mockAuth = "signedOut";
            return;
        }
        loginProc.running = false;
        authorizing = false;
    }

    function reopenAuthPage() {
        if (authUrl !== "")
            Qt.openUrlExternally(authUrl);
    }

    // Deletes the token file; the caller drops what it knew of the account.
    function logout() {
        if (mock) {
            mockAuth = "signedOut";
            return;
        }
        logoutProc.running = true;
        token = null;
    }

    function reloadConfig() {
        if (!mock)
            configFile.reload();
    }

    function setPlayHere(on) {
        settings.play_here = on;
        settingsFile.writeAdapter();
    }

    function readToken() {
        try {
            const parsed = JSON.parse(tokenFile.text());
            token = parsed && parsed.access_token ? parsed : null;
        } catch (e) {
            token = null;
        }
    }

    // Runs the helper's refresh once for every caller waiting on it.
    function refreshToken(ok, fail) {
        _refreshWaiters.push({ ok: ok, fail: fail });
        if (!refreshProc.running) {
            refreshProc.lastError = "";
            refreshProc.lastMessage = "";
            refreshProc.running = true;
        }
    }

    function reloadToken() {
        tokenFile.reload();
        tokenFile.waitForJob();
        readToken();
    }

    function refreshed(code) {
        reloadToken();
        const waiters = _refreshWaiters;
        _refreshWaiters = [];
        if (code === 0 && token) {
            waiters.forEach(w => w.ok());
            return;
        }
        const message = refreshProc.lastMessage || "Couldn't refresh the Spotify sign-in.";
        // A revoked or unknown grant can't recover: sign out cleanly.
        if (code === 2) {
            authError = "Spotify signed Isla out: " + message;
            token = null;
            logoutProc.running = true;
        }
        waiters.forEach(w => w.fail(message));
    }

    JsonAdapter {
        id: config

        property string client_id: ""
        property int redirect_port: 8974
        property string device_name: "Isla"
    }

    JsonAdapter {
        id: settings

        property bool play_here: true
    }

    FileView {
        id: configFile

        path: auth.mock ? "" : auth.configPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: config
    }

    FileView {
        id: settingsFile

        path: auth.mock ? "" : auth.settingsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: settings
    }

    FileView {
        id: tokenFile

        path: auth.mock ? "" : auth.tokenPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: auth.readToken()
        onLoadFailed: auth.token = null
    }

    Process {
        id: loginProc

        command: ["python3", auth.helper, "login", "--client-id", auth.clientId, "--port", String(auth.redirectPort), "--token-file", auth.tokenPath]
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (msg.event === "url") {
                    auth.authUrl = msg.url;
                    Qt.openUrlExternally(msg.url);
                } else if (msg.event === "error") {
                    auth.authError = msg.message;
                }
            }
        }
        onExited: (code, status) => {
            auth.reloadToken();
            auth.authorizing = false;
            if (code !== 0 && auth.authError === "" && auth.token === null)
                auth.authError = "Sign-in stopped before Spotify answered.";
        }
    }

    Process {
        id: refreshProc

        property string lastError: ""
        property string lastMessage: ""

        command: ["python3", auth.helper, "refresh", "--client-id", auth.clientId, "--token-file", auth.tokenPath]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const msg = JSON.parse(line);
                    if (msg.event === "error") {
                        refreshProc.lastError = msg.error;
                        refreshProc.lastMessage = msg.message;
                    }
                } catch (e) {}
            }
        }
        onExited: (code, status) => auth.refreshed(code)
    }

    Process {
        id: logoutProc

        command: ["python3", auth.helper, "logout", "--token-file", auth.tokenPath]
    }
}
