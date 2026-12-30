pragma Singleton

// Spotify service: the one interface the views use; sign-in, Web API, playback and library live in service/.

import QtQuick
import Quickshell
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
    property bool mock: Quickshell.env("ISLA_SPOTIFY_MOCK") === "1" // i18n: not text
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property alias mockAuth: svc.mockAuth
    // In mock mode: how long a GET takes, to see loading states.
    property alias mockLatency: svc.mockLatency

    // ---- Polling holders (island area). Every surface that shows Spotify
    // data holds polling while on screen (kit/ActiveHold); `active` is true
    // while at least one holder is in and Spotify is on (Island settings).
    // A count, not Bindings on `active`: stacked Bindings restore stale
    // values and drop each other.
    readonly property bool active: svc.active

    // `owner`: any object or string; holding twice counts once.
    function hold(owner) {
        svc.hold(owner);
    }
    function release(owner) {
        svc.release(owner);
    }

    readonly property string configPath: svc.auth.configPath
    readonly property string tokenPath: svc.auth.tokenPath
    readonly property string settingsPath: svc.auth.settingsPath
    readonly property string clientId: svc.auth.clientId
    readonly property int redirectPort: svc.auth.redirectPort
    readonly property string redirectUri: svc.auth.redirectUri
    readonly property string deviceName: svc.auth.deviceName
    readonly property bool playHere: svc.auth.playHere
    readonly property bool deviceIsHere: svc.controls.deviceIsHere

    readonly property var token: svc.auth.token
    readonly property bool authorizing: svc.auth.authorizing
    readonly property string authError: svc.auth.authError
    readonly property string authUrl: svc.auth.authUrl
    readonly property string authState: svc.auth.authState
    readonly property bool ready: svc.auth.ready

    readonly property var me: svc.library.me

    readonly property var track: svc.playback.track
    readonly property bool isPlaying: svc.playback.isPlaying
    readonly property bool shuffle: svc.playback.shuffle
    readonly property string repeat: svc.playback.repeat
    readonly property var device: svc.playback.device
    readonly property int volume: svc.playback.volume
    readonly property bool liked: svc.playback.liked
    readonly property string contextUri: svc.playback.contextUri
    readonly property bool stateKnown: svc.playback.stateKnown
    readonly property bool hasTrack: svc.playback.hasTrack
    // Whole seconds played and left (the position itself moves in C++, `clock`).
    readonly property int elapsedSec: svc.playback.elapsedSec
    readonly property int remainingSec: svc.playback.remainingSec
    // Isla.Playback's PlaybackClock (null without the module): the position
    // interpolated and the lyrics followed in C++ each frame; progressMs(),
    // lineAt(ms). Bars anchor to its ProgressEdge (kit/Follow.qml).
    readonly property var clock: svc.playback.clock

    readonly property string notice: svc.commands.notice
    readonly property bool noticeIsError: svc.commands.noticeIsError

    // ---- Final design additions. Each block belongs to one area; stubs
    // below are replaced by that area's service.

    // Player area.
    readonly property bool muted: svc.playback.muted
    readonly property bool isEpisode: track !== null && track.kind === "episode"
    // The cover's dominant color (ColorQuantizer), for the aura; black without a track.
    readonly property color coverTone: svc.playback.coverTone

    // Lyrics area (service/lyrics): { state, lines: [{ t, text, words }], plain, source },
    // state none | loading | word | synced | plain | instrumental | missing | offline | unavailable.
    readonly property var lyrics: svc.lyricsService.lyrics
    readonly property int lyricsOffsetMs: svc.lyricsService.offsetMs
    // Word or synced lyrics with lines, which `clock` follows.
    readonly property bool lyricsSynced: svc.lyricsService.synced
    readonly property int currentLine: svc.lyricsService.currentLine
    // Time before the first line, in whole seconds (as ms).
    readonly property real lyricsUntilFirstMs: svc.lyricsService.untilFirstMs
    readonly property bool lyricStrip: svc.lyricsService.lyricStrip

    // Queue and devices area.
    readonly property var queuedByYou: svc.queueArea.queue.rows
    readonly property bool canUndoQueue: svc.queueArea.queue.canUndo
    readonly property var devices: svc.queueArea.devices.devices
    readonly property string transferringId: svc.queueArea.devices.transferringId
    readonly property bool online: svc.api.online
    readonly property bool premium: svc.auth.premium
    readonly property bool rateLimited: svc.api.rateLimited
    readonly property string authReason: svc.auth.authReason
    // Isla's last library write: { serial, keys } (the browser's stale pages).
    readonly property var libraryWrite: svc.api.lastWrite
    readonly property string noticeKind: notice === "" ? "" : svc.commands.noticeKind
    readonly property string noticeGlyph: notice === "" ? "" : Icons[svc.commands.noticeGlyph] !== undefined ? Icons[svc.commands.noticeGlyph] : svc.commands.noticeGlyph
    // Offline: when the next attempt goes out (ms since the epoch).
    readonly property real retryAt: svc.api.backoffUntil
    // Commands waiting out a rate limit, sent in order when it ends.
    readonly property int pendingChanges: svc.commands.pendingChanges
    property alias mockAuthReason: svc.mockAuthReason
    property alias mockAuthError: svc.mockAuthError

    // A play found no device online: the view opens the device drawer.
    signal deviceNeeded

    function login() {
        svc.auth.login();
    }

    function cancelLogin() {
        svc.auth.cancelLogin();
    }

    function reopenAuthPage() {
        svc.auth.reopenAuthPage();
    }

    function logout() {
        svc.logout();
    }

    // say(text, isError) or say(text, kind, glyph, ms): see PlayerCommands.say.
    function say(text, kind, glyph, ms) {
        svc.commands.say(text, kind, glyph, ms);
    }

    function formatTime(ms) {
        return Format.formatTime(ms);
    }

    function togglePlay() {
        svc.controls.togglePlay();
    }

    function next() {
        svc.queueArea.queue.next(() => svc.controls.next());
    }

    function previous() {
        svc.controls.previous();
    }

    function seek(ms) {
        svc.controls.seek(ms);
    }

    function seekBy(deltaMs) {
        svc.controls.seekBy(deltaMs);
    }

    function setVolume(percent) {
        svc.controls.setVolume(percent);
    }

    function toggleShuffle() {
        svc.controls.toggleShuffle();
    }

    function cycleRepeat() {
        svc.controls.cycleRepeat();
    }

    function toggleLike() {
        svc.controls.toggleLike();
    }

    function setPlayHere(on) {
        svc.controls.setPlayHere(on);
    }

    function play(spec) {
        svc.controls.play(spec);
    }

    // IPC (IslaIpc openSpotifyUri): "playing", "signed-out" or "unsupported".
    function openUri(link) {
        return svc.controls.openUri(link);
    }

    function addToQueue(row) {
        svc.queueArea.queue.append(row);
    }

    function activate(row) {
        return svc.controls.activate(row);
    }

    function load(kind, arg, cb) {
        svc.library.load(kind, arg, cb);
    }

    function loadAt(kind, arg, offset, cb) {
        svc.library.loadAt(kind, arg, offset, cb);
    }

    // Browse area.
    // Saves (on) or removes an album, playlist, artist or show; cb(ok).
    function saveToLibrary(uri, on, cb) {
        svc.library.saveToLibrary(uri, on, cb);
    }

    // Player area.
    function toggleMute() {
        svc.controls.toggleMute();
    }

    // Lyrics area.
    function setLyricStrip(on) {
        svc.lyricsService.setLyricStrip(on);
    }

    function retryLyrics() {
        svc.lyricsService.retry();
    }

    function nudgeLyrics(deltaMs) {
        svc.lyricsService.nudge(deltaMs);
    }

    // Harness hook (mock mode): LRCLIB answers ok | offline | hang.
    function setMockLyrics(mode) {
        svc.lyricsService.setMockMode(mode);
    }

    // Queue and devices area.
    function queueMove(index, delta) {
        return svc.queueArea.queue.move(index, delta);
    }

    function queueRemove(index) {
        svc.queueArea.queue.remove(index);
    }

    function queueUndo() {
        svc.queueArea.queue.undo();
    }

    // One-call delegates kept on one line: this file is the whole service
    // contract of every area and stays under the size limit.
    function refreshDevices() {
        svc.queueArea.devices.refresh();
    }
    function transfer(deviceId) {
        svc.queueArea.devices.transfer(deviceId);
    }
    // Harness hook: replace Isla's queue with these rows (no undo, no notice).
    function setMockQueue(rows) {
        svc.queueArea.queue.replace(rows);
    }

    // Harness hook: switch the mock account situation (a name, or a JSON
    // patch of store fields, see dev/mock/state/player-state.js) and refetch the
    // state and the liked flag; `forget` drops what the client knew, as at
    // startup (the connecting state).
    function setMockScenario(name, forget) {
        svc.setMockScenario(name, forget);
    }

    SpotifyServices {
        id: svc

        mock: root.mock
        onDeviceNeeded: root.deviceNeeded()
    }
}
