pragma Singleton

// Spotify service: the one interface the views use; sign-in, Web API, playback and library live in service/.

import QtQuick
import Quickshell
import qs.apps.spotify.service
import "service/format.js" as Format

// Spotify Web API client for the island, assembled from service/:
//   SpotifyAuth      PKCE sign-in through setup/spotify_auth.py, config, token
//   SpotifyApi       authorized requests (or dev/mock-backend.js), backoff
//   PlaybackState    polled player state, interpolated position, liked flag
//   PlayerCommands   commands to a Connect device, transfer, notices
//   PlayerControls   transport and starting playback from rows and links
//   SpotifyLibrary   the account, search and library pages as view rows
// Polling runs only while `active` (a view is shown).
Singleton {
    id: root

    // ISLA_SPOTIFY_MOCK=1 swaps the network for dev/mock-backend.js.
    property bool mock: Quickshell.env("ISLA_SPOTIFY_MOCK") === "1"
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property alias mockAuth: auth.mockAuth
    // In mock mode: how long a GET takes, to see loading states.
    property alias mockLatency: api.mockLatency
    // Set by the view while it is shown; drives polling.
    property bool active: false

    readonly property string configPath: auth.configPath
    readonly property string tokenPath: auth.tokenPath
    readonly property string settingsPath: auth.settingsPath
    readonly property string clientId: auth.clientId
    readonly property int redirectPort: auth.redirectPort
    readonly property string redirectUri: auth.redirectUri
    readonly property string deviceName: auth.deviceName
    readonly property bool playHere: auth.playHere
    readonly property bool deviceIsHere: controls.deviceIsHere

    readonly property var token: auth.token
    readonly property bool authorizing: auth.authorizing
    readonly property string authError: auth.authError
    readonly property string authUrl: auth.authUrl
    readonly property string authState: auth.authState
    readonly property bool ready: auth.ready

    readonly property var me: library.me

    readonly property var track: playback.track
    readonly property bool isPlaying: playback.isPlaying
    readonly property bool shuffle: playback.shuffle
    readonly property string repeat: playback.repeat
    readonly property var device: playback.device
    readonly property int volume: playback.volume
    readonly property bool liked: playback.liked
    readonly property string contextUri: playback.contextUri
    readonly property bool stateKnown: playback.stateKnown
    readonly property bool hasTrack: playback.hasTrack
    readonly property real progressMs: playback.progressMs

    readonly property string notice: commands.notice
    readonly property bool noticeIsError: commands.noticeIsError

    function login() {
        auth.login();
    }

    function cancelLogin() {
        auth.cancelLogin();
    }

    function reopenAuthPage() {
        auth.reopenAuthPage();
    }

    function logout() {
        auth.logout();
        if (mock)
            return;
        library.me = null;
        playback.applyState(null);
    }

    function say(text, isError) {
        commands.say(text, isError);
    }

    function formatTime(ms) {
        return Format.formatTime(ms);
    }

    function togglePlay() {
        controls.togglePlay();
    }

    function next() {
        controls.next();
    }

    function previous() {
        controls.previous();
    }

    function seek(ms) {
        controls.seek(ms);
    }

    function seekBy(deltaMs) {
        controls.seekBy(deltaMs);
    }

    function setVolume(percent) {
        controls.setVolume(percent);
    }

    function toggleShuffle() {
        controls.toggleShuffle();
    }

    function cycleRepeat() {
        controls.cycleRepeat();
    }

    function toggleLike() {
        controls.toggleLike();
    }

    function setPlayHere(on) {
        controls.setPlayHere(on);
    }

    function play(spec) {
        controls.play(spec);
    }

    // IPC (shell.qml openSpotifyUri): "playing", "signed-out" or "unsupported".
    function openUri(link) {
        return controls.openUri(link);
    }

    function addToQueue(row) {
        controls.addToQueue(row);
    }

    function activate(row) {
        return controls.activate(row);
    }

    function load(kind, arg, cb) {
        library.load(kind, arg, cb);
    }

    function loadMore(kind, arg, url, cb) {
        library.loadMore(kind, arg, url, cb);
    }

    // Harness hook: switch the mock account situation and refetch.
    function setMockScenario(name) {
        api.setMockScenario(name);
        playback.fetchState();
    }

    onReadyChanged: {
        if (ready) {
            library.fetchMe();
            if (active)
                playback.fetchState();
        }
    }
    onActiveChanged: {
        if (active) {
            auth.reloadConfig();
            library.fetchMe();
            playback.fetchState();
        }
    }

    SpotifyAuth {
        id: auth

        mock: root.mock
    }

    SpotifyApi {
        id: api

        auth: auth
        mock: root.mock
    }

    PlaybackState {
        id: playback

        api: api
        active: root.active
        ready: root.ready
    }

    PlayerCommands {
        id: commands

        api: api
        playback: playback
        deviceName: root.deviceName
    }

    PlayerControls {
        id: controls

        api: api
        auth: auth
        playback: playback
        commands: commands
    }

    SpotifyLibrary {
        id: library

        api: api
        ready: root.ready
    }
}
