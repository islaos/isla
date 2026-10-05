// Spotify player commands: sends them to a Connect device, wakes one when none is active, moves playback, and says what went wrong.
import QtQuick
import Quickshell

Scope {
    id: commands

    required property SpotifyApi api
    required property PlaybackState playback
    // Name of this machine's Connect device (spotifyd).
    property string deviceName: ""

    // A short line the views show in place of the device, for a while.
    property string notice: ""
    property bool noticeIsError: false

    function say(text, isError) {
        notice = text;
        noticeIsError = isError === true;
        noticeTimer.restart();
    }

    // Calls the wanted Connect device back with its id: the active one, the
    // configured `device_name`, or any unrestricted device.
    function withDevice(cb) {
        api.request("GET", "/me/player/devices", {}, (status, body) => {
            const list = (body && body.devices) || [];
            const pick = list.find(d => d.is_active && !d.is_restricted)
                || list.find(d => d.name === commands.deviceName && !d.is_restricted)
                || list.find(d => !d.is_restricted);
            if (!pick) {
                commands.say(status === 200 ? "No device online. Start spotifyd or open Spotify elsewhere." : api.errorText(status, body), true);
                return;
            }
            cb(pick.id);
        });
    }

    // Calls back with the id of this machine's Connect device (`device_name`).
    function withHere(cb) {
        api.request("GET", "/me/player/devices", {}, (status, body) => {
            const list = (body && body.devices) || [];
            const here = list.find(d => d.name === commands.deviceName && !d.is_restricted);
            if (!here) {
                commands.say(status === 200 ? "\u201c" + commands.deviceName + "\u201d is offline. Is spotifyd running?" : api.errorText(status, body), true);
                return;
            }
            cb(here.id);
        });
    }

    // Sends a player command; when Spotify says no device is active, wakes
    // one and sends it again targeted at that device. done(ok, status, body)
    // returns true when it handled a failure itself.
    function command(method, path, query, body, done) {
        query = query || {};
        api.request(method, path, { query: query, body: body }, (status, resp, err) => {
            const reason = resp && resp.error ? resp.error.reason : "";
            if (status === 404 && reason === "NO_ACTIVE_DEVICE" && !query.device_id) {
                commands.withDevice(id => commands.command(method, path, Object.assign({}, query, { device_id: id }), body, done));
                return;
            }
            const ok = status >= 200 && status < 300;
            if (!ok && !(done && done(false, status, resp)))
                commands.say(err, true);
            if (ok && done)
                done(true, status, resp);
            playback.refetchSoon();
        });
    }

    // Moves playback to `deviceId`. spotifyd takes the transfer but ignores
    // its `play: true` and lands paused, so resuming is a separate play
    // aimed at the device, sent once the transfer is accepted.
    function transfer(deviceId, resume, quiet) {
        const play = resume !== undefined ? resume : (playback.isPlaying || !playback.track);
        command("PUT", "/me/player", {}, { device_ids: [deviceId], play: play }, ok => {
            if (ok && play)
                commands.command("PUT", "/me/player/play", { device_id: deviceId }, null);
            if (ok && !quiet)
                commands.say("Playing on the selected device");
            return false;
        });
        playback.hold();
    }

    Timer {
        id: noticeTimer

        interval: 4200
        onTriggered: commands.notice = ""
    }
}
