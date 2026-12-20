// Spotify sign-in: client config and settings files, the token file, and the PKCE helper processes.
import QtQuick
import Quickshell
import qs.services.state

// Sign-in is Authorization Code with PKCE through setup/spotify_auth.py,
// which also refreshes tokens and is the only writer of the token file
// (0600). This object reads that file and runs the helper.
Scope {
    id: auth

    required property bool mock
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property string mockAuth: "ready"

    readonly property string configPath: files.configPath
    readonly property string tokenPath: files.tokenPath
    readonly property string settingsPath: files.settingsPath
    readonly property string helper: Quickshell.shellPath("apps/spotify/setup/spotify_auth.py")

    readonly property string clientId: mock ? "mock" : files.config.client_id.trim()
    readonly property int redirectPort: files.config.redirect_port
    readonly property string redirectUri: "http://127.0.0.1:" + redirectPort + "/callback"
    // Name of the Spotify Connect device to wake when nothing is active.
    readonly property string deviceName: files.config.device_name
    // When on, starting playback from Isla pulls it onto the Isla device
    // (spotifyd) even if another device (TV, phone, the official app) was
    // active. Pausing, skipping and seeking never move playback.
    readonly property bool playHere: files.settings.play_here
    // False once a player command answered 403 PREMIUM_REQUIRED (/me has no
    // `product` since February 2026); remembered until a command succeeds.
    readonly property bool premium: !files.settings.premium_required

    property var token: null
    property bool authorizing: false
    property string authError: ""
    property string authUrl: ""
    // "expired" when Spotify refused the refresh token (the session ended).
    property string authReason: ""
    // Set when sign-in finishes (authorizing to ready); the greeting clears it.
    property bool justSignedIn: false
    property string _lastState: ""

    readonly property string authState: mock ? mockAuth
        : clientId === "" ? "unconfigured"
        : authorizing ? "authorizing"
        : token && token.refresh_token ? "ready" : "signedOut"
    // Island settings' Spotify switch: off, Isla's Spotify is not ready,
    // so nothing polls or plays, and SpotifyApi sends nothing.
    readonly property bool enabled: IslaState.spotifyEnabled
    readonly property bool ready: enabled && authState === "ready"

    onAuthStateChanged: {
        if (authState === "ready" && _lastState === "authorizing")
            justSignedIn = true;
        _lastState = authState;
    }

    function login() {
        authReason = "";
        if (mock) {
            mockAuth = "authorizing";
            return;
        }
        if (clientId === "" || procs.loginProc.running)
            return;
        authError = "";
        authUrl = "";
        authorizing = true;
        procs.loginProc.running = true;
    }

    function cancelLogin() {
        if (mock) {
            mockAuth = "signedOut";
            return;
        }
        procs.loginProc.running = false;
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
        procs.logoutProc.running = true;
        token = null;
    }

    function reloadConfig() {
        if (!mock)
            files.configFile.reload();
    }

    function setPlayHere(on) {
        files.settings.play_here = on;
        files.settingsFile.writeAdapter();
    }

    function setPremium(on) {
        if (files.settings.premium_required === !on)
            return;
        files.settings.premium_required = !on;
        if (!mock)
            files.settingsFile.writeAdapter();
    }

    // Spotify refused the refresh token: drop it and ask to sign in again,
    // calmly (the technical message goes to the log).
    function expire(message) {
        console.warn("Spotify sign-in ended:", message);
        authReason = "expired";
        token = null;
        if (mock)
            mockAuth = "signedOut";
        else
            procs.logoutProc.running = true;
    }

    function readToken() {
        try {
            const parsed = JSON.parse(files.tokenFile.text());
            token = parsed && parsed.access_token ? parsed : null;
        } catch (e) {
            token = null;
        }
    }

    // Runs the helper's refresh once for every caller waiting on it.
    function refreshToken(ok, fail) {
        procs.refreshToken(ok, fail);
    }

    function reloadToken() {
        files.tokenFile.reload();
        files.tokenFile.waitForJob();
        readToken();
    }

    AuthFiles {
        id: files

        mock: auth.mock
        onTokenLoaded: auth.readToken()
        onTokenFailed: auth.token = null
    }

    AuthProcs {
        id: procs

        owner: auth
    }
}
