// Spotify transport: play, pause, skip, seek, volume, shuffle, repeat, like, and starting rows, specs and links.
import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.apps.spotify.service.auth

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
        playback.pinPosition(playback.positionMs());
        playback.isPlaying = playing;
        playback.hold();
        commands.command("PUT", playing ? "/me/player/play" : "/me/player/pause", {}, null); // i18n: not text
    }

    function next() {
        if (!ready)
            return;
        playback.pinPosition(0);
        commands.command("POST", "/me/player/next", {}, null); // i18n: not text
        playback.hold();
    }

    function previous() {
        if (!ready)
            return;
        commands.command("POST", "/me/player/previous", {}, null); // i18n: not text
        playback.hold();
    }

    function seek(ms) {
        if (!playback.track)
            return;
        const target = Math.round(Math.max(0, Math.min(playback.track.durationMs - 500, ms)));
        playback.pinPosition(target);
        playback.hold();
        commands.command("PUT", "/me/player/seek", { // i18n: not text
            position_ms: target
        }, null);
    }

    function seekBy(deltaMs) {
        seek(playback.positionMs() + deltaMs);
    }

    function setVolume(percent) {
        volume.setVolume(percent);
    }

    function toggleMute() {
        volume.toggleMute();
    }

    function toggleShuffle() {
        if (!ready)
            return;
        playback.shuffle = !playback.shuffle;
        playback.hold();
        commands.command("PUT", "/me/player/shuffle", { // i18n: not text
            state: playback.shuffle
        }, null);
    }

    function cycleRepeat() {
        if (!ready)
            return;
        const repeat = playback.repeat;
        playback.repeat = repeat === "off" ? "context" : repeat === "context" ? "track" : "off";
        playback.hold();
        commands.command("PUT", "/me/player/repeat", { // i18n: not text
            state: playback.repeat
        }, null);
    }

    // Saves or removes the track (Liked Songs) or the episode (Your Episodes).
    function toggleLike() {
        like.toggle();
    }

    function play(spec) {
        starter.play(spec);
    }

    // Plays what a link names; see PlayStarter.
    function openUri(link) {
        return starter.openUri(link);
    }

    function skipTo(count) {
        starter.skipTo(count);
    }

    function activate(row) {
        return starter.activate(row);
    }

    PlayStarter {
        id: starter

        auth: controls.auth
        playback: controls.playback
        commands: controls.commands
        ready: controls.ready
        deviceIsHere: controls.deviceIsHere
    }

    VolumeControl {
        id: volume

        playback: controls.playback
        commands: controls.commands
    }

    LikeToggle {
        id: like

        api: controls.api
        playback: controls.playback
        commands: controls.commands
    }
}
