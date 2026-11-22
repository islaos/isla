pragma Singleton

// Spotify service: the one interface the views use; sign-in, Web API, playback and library live in service/.

import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.apps.spotify.service.lyrics
import qs.apps.spotify.service.queue
import "service/format.js" as Format

// Spotify Web API client for the island, assembled from service/:
//   SpotifyAuth      PKCE sign-in through setup/spotify_auth.py, config, token
//   SpotifyApi       authorized requests (or dev/mock-backend.js), backoff
//   PlaybackState    polled player state, interpolated position, liked flag
//   PlayerCommands   commands to a Connect device, transfer, notices
//   PlayerControls   transport and starting playback from rows and links
//   SpotifyLibrary   the account, search and library pages as view rows
// Polling runs only while `active` (at least one holder, see hold()).
Singleton {
    id: root

    // ISLA_SPOTIFY_MOCK=1 swaps the network for dev/mock-backend.js.
    property bool mock: Quickshell.env("ISLA_SPOTIFY_MOCK") === "1"
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property alias mockAuth: auth.mockAuth
    // In mock mode: how long a GET takes, to see loading states.
    property alias mockLatency: api.mockLatency

    // ---- Polling holders (island area). Every surface that shows Spotify
    // data holds polling while on screen (kit/ActiveHold); `active` is true
    // while at least one holder is in and Spotify is on (Island settings).
    // A count, not Bindings on `active`: stacked Bindings restore stale
    // values and drop each other.
    property var _holders: []
    readonly property bool active: _holders.length > 0 && auth.enabled

    // `owner`: any object or string; holding twice counts once.
    function hold(owner) {
        if (_holders.indexOf(owner) < 0)
            _holders = _holders.concat([owner]);
    }

    function release(owner) {
        if (_holders.indexOf(owner) >= 0)
            _holders = _holders.filter(o => o !== owner);
    }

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
    // Whole seconds played and left (the position itself moves in C++, `clock`).
    readonly property int elapsedSec: playback.elapsedSec
    readonly property int remainingSec: playback.remainingSec
    // Isla.Playback's PlaybackClock (null without the module): the position
    // interpolated and the lyrics followed in C++ each frame; progressMs(),
    // lineAt(ms). Bars anchor to its ProgressEdge (kit/Follow.qml).
    readonly property var clock: playback.clock

    readonly property string notice: commands.notice
    readonly property bool noticeIsError: commands.noticeIsError

    // ---- Final design additions. Each block belongs to one area; stubs
    // below are replaced by that area's service.

    // Player area.
    readonly property bool muted: playback.muted
    readonly property bool isEpisode: track !== null && track.kind === "episode"
    // The cover's dominant color (ColorQuantizer), for the aura; black without a track.
    readonly property color coverTone: playback.coverTone

    // Lyrics area (service/lyrics): { state, lines: [{ t, text, words }], plain, source },
    // state none | loading | word | synced | plain | instrumental | missing | offline | unavailable.
    readonly property var lyrics: lyricsService.lyrics
    readonly property int lyricsOffsetMs: lyricsService.offsetMs
    // Word or synced lyrics with lines, which `clock` follows.
    readonly property bool lyricsSynced: lyricsService.synced
    readonly property int currentLine: lyricsService.currentLine
    // Time before the first line, in whole seconds (as ms).
    readonly property real lyricsUntilFirstMs: lyricsService.untilFirstMs
    readonly property bool lyricStrip: lyricsService.lyricStrip

    // Queue and devices area.
    readonly property var queuedByYou: queueArea.queue.rows
    readonly property bool canUndoQueue: queueArea.queue.canUndo
    readonly property var devices: queueArea.devices.devices
    readonly property string transferringId: queueArea.devices.transferringId
    readonly property bool online: api.online
    readonly property bool premium: auth.premium
    readonly property bool rateLimited: api.rateLimited
    readonly property string authReason: auth.authReason
    // Isla's last library write: { serial, keys } (the browser's stale pages).
    readonly property var libraryWrite: api.lastWrite
    readonly property string noticeKind: notice === "" ? "" : commands.noticeKind
    readonly property string noticeGlyph: notice === "" ? "" : Icons[commands.noticeGlyph] !== undefined ? Icons[commands.noticeGlyph] : commands.noticeGlyph
    // Offline: when the next attempt goes out (ms since the epoch).
    readonly property real retryAt: api.backoffUntil
    // Commands waiting out a rate limit, sent in order when it ends.
    readonly property int pendingChanges: commands.pendingChanges
    property alias mockAuthReason: auth.authReason
    property alias mockAuthError: auth.authError

    // A play found no device online: the view opens the device drawer.
    signal deviceNeeded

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

    // say(text, isError) or say(text, kind, glyph, ms): see PlayerCommands.say.
    function say(text, kind, glyph, ms) {
        commands.say(text, kind, glyph, ms);
    }

    function formatTime(ms) {
        return Format.formatTime(ms);
    }

    function togglePlay() {
        controls.togglePlay();
    }

    function next() {
        queueArea.queue.next(() => controls.next());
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

    // IPC (IslaIpc openSpotifyUri): "playing", "signed-out" or "unsupported".
    function openUri(link) {
        return controls.openUri(link);
    }

    function addToQueue(row) {
        queueArea.queue.append(row);
    }

    function activate(row) {
        return controls.activate(row);
    }

    function load(kind, arg, cb) {
        library.load(kind, arg, cb);
    }

    function loadAt(kind, arg, offset, cb) {
        library.loadAt(kind, arg, offset, cb);
    }

    // Browse area.
    // Saves (on) or removes an album, playlist, artist or show; cb(ok).
    function saveToLibrary(uri, on, cb) {
        library.saveToLibrary(uri, on, cb);
    }

    // ---- Final design contract functions (stubs until each area lands).

    // Player area.
    function toggleMute() {
        controls.toggleMute();
    }

    // Lyrics area.
    function setLyricStrip(on) {
        lyricsService.setLyricStrip(on);
    }

    function retryLyrics() {
        lyricsService.retry();
    }

    function nudgeLyrics(deltaMs) {
        lyricsService.nudge(deltaMs);
    }

    // Harness hook (mock mode): LRCLIB answers ok | offline | hang.
    function setMockLyrics(mode) {
        lyricsService.setMockMode(mode);
    }

    // Queue and devices area.
    function queueMove(index, delta) {
        return queueArea.queue.move(index, delta);
    }

    function queueRemove(index) {
        queueArea.queue.remove(index);
    }

    function queueUndo() {
        queueArea.queue.undo();
    }

    // One-call delegates kept on one line: this file is the whole service
    // contract of every area and stays under the size limit.
    function refreshDevices() { queueArea.devices.refresh(); }
    function transfer(deviceId) { queueArea.devices.transfer(deviceId); }
    // Harness hook: replace Isla's queue with these rows (no undo, no notice).
    function setMockQueue(rows) { queueArea.queue.replace(rows); }

    // Harness hook: switch the mock account situation (a name, or a JSON
    // patch of store fields, see dev/mock/player-state.js) and refetch the
    // state and the liked flag; `forget` drops what the client knew, as at
    // startup (the connecting state).
    function setMockScenario(name, forget) {
        api.setMockScenario(name);
        if (forget) {
            playback.track = null;
            playback.stateKnown = false;
        }
        playback.fetchState();
        playback.checkLiked();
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
        onDeviceNeeded: root.deviceNeeded()
    }

    QueueDevices {
        id: queueArea

        auth: auth
        library: library
        commands: commands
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

    LyricsService {
        id: lyricsService

        track: root.track
        playback: playback
        api: api
        mock: root.mock
        active: root.active
    }
}
