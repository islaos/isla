// Starting playback: a play spec with its fallback, a link, a queue skip, or the action of a browser row.
import QtQuick
import Quickshell
import qs.apps.spotify.service.place
import "../links.js" as Links
import qs.apps.spotify.service.auth

Scope {
    id: root

    required property SpotifyAuth auth
    required property PlaybackState playback
    required property PlayerCommands commands
    required property bool ready
    required property bool deviceIsHere

    // spec: { context_uri, offset, uris } as PUT /me/player/play takes it,
    // plus an optional `fallback` body tried when Spotify rejects the first.
    function play(spec) {
        if (!ready || !spec)
            return;
        const body = {};
        for (const k of ["context_uri", "offset", "uris", "position_ms"])
            if (spec[k] !== undefined)
                body[k] = spec[k];
        const go = deviceId => commands.command("PUT", "/me/player/play", deviceId ? { // i18n: not text
                device_id: deviceId
            } : {}, body, (ok, status, resp) => {
                const reason = resp && resp.error ? resp.error.reason : "";
                if (ok || !spec.fallback || (status !== 400 && status !== 404) || reason === "NO_ACTIVE_DEVICE") // i18n: not text
                    return false;
                root.play(spec.fallback);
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
    // an album, playlist, artist or show as the context. Returns "playing"
    // (the next open shows the player, not the saved place), "signed-out"
    // (nothing played) or "unsupported" (also while Spotify is off in
    // Island settings, so isla-open sends the link to the browser).
    function openUri(link) {
        const uri = Links.uriOf(link);
        if (uri === "" || !auth.enabled)
            return "unsupported"; // i18n: not text
        if (!ready)
            return "signed-out";
        const kind = uri.split(":")[1];
        play(kind === "track" || kind === "episode" ? {
            uris: [uri]
        } : {
            context_uri: uri
        });
        SpotifyPlace.openOn("player");
        return "playing"; // i18n: not text
    }

    // No API jumps into the queue, so skip forward one track at a time.
    function skipTo(count) {
        if (count <= 0)
            return;
        commands.command("POST", "/me/player/next", {}, null, ok => { // i18n: not text
            if (ok && count > 1)
                root.skipTo(count - 1);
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
}
