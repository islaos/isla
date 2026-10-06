// Spotify transport: play, pause, skip, seek, volume, shuffle, repeat, like, and starting rows, specs and links.
import QtQuick
import Quickshell
import "links.js" as Links

// Every action updates the state optimistically and holds it against the
// stale snapshot Spotify reports for a moment after a command.
Scope {
    id: controls

    required property SpotifyApi api
    required property SpotifyAuth auth
    required property PlaybackState playback
    required property PlayerCommands commands

    readonly property bool ready: auth.ready
    readonly property bool deviceIsHere: playback.device !== null && playback.device.name === auth.deviceName

    function setPlayHere(on) {
        auth.setPlayHere(on);
        if (on && playback.device && !deviceIsHere && playback.isPlaying)
            commands.withHere(id => controls.commands.transfer(id, true));
    }

    function togglePlay() {
        if (!ready)
            return;
        if (!playback.device || !playback.track || (!playback.isPlaying && auth.playHere && !deviceIsHere)) {
            // Nothing active, or paused elsewhere while "play here" is on:
            // move playback to the device and resume where Spotify left off.
            const resume = id => controls.commands.transfer(id, true, true);
            if (auth.playHere)
                commands.withHere(resume);
            else
                commands.withDevice(resume);
            playback.hold();
            return;
        }
        const playing = !playback.isPlaying;
        playback.pinPosition(playback.progressMs);
        playback.isPlaying = playing;
        playback.hold();
        commands.command("PUT", playing ? "/me/player/play" : "/me/player/pause", {}, null);
    }

    function next() {
        if (!ready)
            return;
        playback.pinPosition(0);
        commands.command("POST", "/me/player/next", {}, null);
        playback.hold();
    }

    function previous() {
        if (!ready)
            return;
        commands.command("POST", "/me/player/previous", {}, null);
        playback.hold();
    }

    function seek(ms) {
        if (!playback.track)
            return;
        const target = Math.round(Math.max(0, Math.min(playback.track.durationMs - 500, ms)));
        playback.pinPosition(target);
        playback.hold();
        commands.command("PUT", "/me/player/seek", { position_ms: target }, null);
    }

    function seekBy(deltaMs) {
        seek(playback.progressMs + deltaMs);
    }

    function setVolume(percent) {
        if (!playback.device || !playback.device.supportsVolume)
            return;
        playback.muted = false;
        sendVolume(percent);
    }

    function sendVolume(percent) {
        playback.volume = Math.round(Math.max(0, Math.min(100, percent)));
        playback.pendingVolume = playback.volume;
        volumeDebounce.restart();
    }

    // Spotify has no mute: remember the level, send 0, and send the level
    // back on unmute.
    function toggleMute() {
        if (!playback.device || !playback.device.supportsVolume)
            return;
        if (playback.muted) {
            playback.muted = false;
            sendVolume(playback.muteLevel > 0 ? playback.muteLevel : 50);
            return;
        }
        playback.muteLevel = playback.volume;
        playback.muted = true;
        sendVolume(0);
    }

    function toggleShuffle() {
        if (!ready)
            return;
        playback.shuffle = !playback.shuffle;
        playback.hold();
        commands.command("PUT", "/me/player/shuffle", { state: playback.shuffle }, null);
    }

    function cycleRepeat() {
        if (!ready)
            return;
        const repeat = playback.repeat;
        playback.repeat = repeat === "off" ? "context" : repeat === "context" ? "track" : "off";
        playback.hold();
        commands.command("PUT", "/me/player/repeat", { state: playback.repeat }, null);
    }

    // Saves or removes the track (Liked Songs) or the episode (Your Episodes).
    function toggleLike() {
        const track = playback.track;
        if (!track || track.uri.indexOf("spotify:local:") === 0)
            return;
        const want = !playback.liked;
        const episode = track.kind === "episode";
        playback.liked = want;
        api.request(want ? "PUT" : "DELETE", "/me/library", { query: { uris: track.uri } }, (status, body, err) => {
            if (status >= 300) {
                controls.playback.liked = !want;
                controls.commands.say(err, true);
                return;
            }
            const place = episode ? "Your Episodes" : "Liked Songs";
            const glyph = episode ? (want ? "bookmark" : "bookmarkOutline") : (want ? "heart" : "heartOutline");
            controls.commands.say((want ? "Saved to " : "Removed from ") + place, want ? "ok" : "info", glyph, 2400);
        });
    }

    // spec: { context_uri, offset, uris } as PUT /me/player/play takes it,
    // plus an optional `fallback` body tried when Spotify rejects the first.
    function play(spec) {
        if (!ready || !spec)
            return;
        const body = {};
        for (const k of ["context_uri", "offset", "uris", "position_ms"])
            if (spec[k] !== undefined)
                body[k] = spec[k];
        const go = deviceId => commands.command("PUT", "/me/player/play", deviceId ? { device_id: deviceId } : {}, body, (ok, status, resp) => {
            const reason = resp && resp.error ? resp.error.reason : "";
            if (ok || !spec.fallback || (status !== 400 && status !== 404) || reason === "NO_ACTIVE_DEVICE")
                return false;
            controls.play(spec.fallback);
            return true;
        });
        playback.isPlaying = true;
        playback.hold();
        if (auth.playHere && !deviceIsHere)
            commands.withHere(go);
        else if (playback.device)
            go("");
        else
            commands.withDevice(go);
    }

    // Plays what a link names (see links.js): a track or an episode alone,
    // an album, playlist, artist or show as the context. Returns "playing",
    // "signed-out" (nothing played) or "unsupported".
    function openUri(link) {
        const uri = Links.uriOf(link);
        if (uri === "")
            return "unsupported";
        if (!ready)
            return "signed-out";
        const kind = uri.split(":")[1];
        play(kind === "track" || kind === "episode" ? { uris: [uri] } : { context_uri: uri });
        return "playing";
    }

    function addToQueue(row) {
        if (!ready || !row || !row.uri)
            return;
        commands.command("POST", "/me/player/queue", { uri: row.uri }, null, ok => {
            if (ok)
                controls.commands.say("Added \u201c" + row.title + "\u201d to the queue");
            return false;
        });
    }

    // No API jumps into the queue, so skip forward one track at a time.
    function skipTo(count) {
        if (count <= 0)
            return;
        commands.command("POST", "/me/player/next", {}, null, ok => {
            if (ok && count > 1)
                controls.skipTo(count - 1);
            return false;
        });
        playback.hold();
    }

    // Does what Enter on a row means: play it, jump to it in the queue, or
    // move playback to that device. Returns false when the row has no action.
    function activate(row) {
        if (!row || !row.play)
            return false;
        if (row.play.skip !== undefined)
            skipTo(row.play.skip);
        else if (row.play.device !== undefined)
            commands.transfer(row.play.device);
        else
            play(row.play);
        return true;
    }

    Timer {
        id: volumeDebounce

        interval: 220
        onTriggered: {
            const value = controls.playback.pendingVolume;
            controls.commands.command("PUT", "/me/player/volume", { volume_percent: value }, null, () => {
                if (controls.playback.pendingVolume === value)
                    controls.playback.pendingVolume = -1;
                return false;
            });
        }
    }
}
