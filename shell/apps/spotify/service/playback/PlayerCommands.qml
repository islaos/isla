// Spotify player commands: sends them to a Connect device, wakes one when none is active, moves playback, waits out rate limits, and says what happened.
import QtQuick
import Quickshell
import qs.apps.spotify.service

Scope {
    id: commands

    required property SpotifyApi api
    required property PlaybackState playback
    // Name of this machine's Connect device (spotifyd).
    property string deviceName: ""

    // A short line the views show in place of the device, for a while:
    // kind info | ok | error, glyph the name of an Icons property or a glyph.
    property string notice: ""
    property string noticeKind: ""
    property string noticeGlyph: ""
    readonly property bool noticeIsError: noticeKind === "error"
    // Commands made while Spotify asked to back off (429), sent in order when it ends.
    property var _outbox: []
    readonly property int pendingChanges: _outbox.length

    // A command found no device online to play on.
    signal deviceNeeded

    // kind: "info" | "ok" | "error", or a bool (true is "error"). ms: how
    // long it stays (default 4200), 0 keeps it until the next one.
    function say(text, kind, glyph, ms) {
        notice = text;
        noticeKind = kind === true ? "error" : typeof kind === "string" && kind !== "" ? kind : "info";
        noticeGlyph = glyph || (noticeKind === "error" ? "alert" : "");
        noticeTimer.interval = ms === undefined ? 4200 : ms;
        if (ms === 0)
            noticeTimer.stop();
        else
            noticeTimer.restart();
    }

    function clearNotice(text) {
        if (text === undefined || notice === text)
            notice = "";
    }

    function sayError(status, body, text) {
        say(text || api.errorText(status, body), "error", api.errorGlyph(status, body));
    }

    function noDevice() {
        say(qsTrId("spotify.playerCommands.noDeviceOnlineToPlay"), "error", "speakerOff");
        deviceNeeded();
    }

    function withDevice(cb) {
        lookup.withDevice(cb);
    }

    function withHere(cb) {
        lookup.withHere(cb);
    }

    // Sends a player command; when Spotify says no device is active, wakes
    // one and sends it again targeted at that device. During a 429 backoff
    // it waits in the outbox. done(ok, status, body) returns true when it
    // handled a failure itself.
    function command(method, path, query, body, done) {
        query = query || {};
        if (api.rateLimited) {
            hold({
                method: method,
                path: path,
                query: query,
                body: body,
                done: done
            });
            return;
        }
        api.request(method, path, {
            query: query,
            body: body
        }, (status, resp, err) => {
            const reason = resp && resp.error ? resp.error.reason : "";
            if (status === 404 && reason === "NO_ACTIVE_DEVICE" && !query.device_id) { // i18n: not text
                commands.withDevice(id => commands.command(method, path, Object.assign({}, query, {
                        device_id: id
                    }), body, done));
                return;
            }
            if (status === 429) {
                commands.hold({
                    method: method,
                    path: path,
                    query: query,
                    body: body,
                    done: done
                });
                return;
            }
            const ok = status >= 200 && status < 300;
            if (ok || reason === "PREMIUM_REQUIRED") // i18n: not text
                commands.api.auth.setPremium(ok);
            if (!ok && !(done && done(false, status, resp)))
                commands.sayError(status, resp, err);
            if (ok && done)
                done(true, status, resp);
            playback.refetchSoon();
        });
    }

    function hold(job) {
        _outbox = _outbox.concat([job]);
        say(api.errorText(429, null), "info", "timerSand", 0);
    }

    // Sends what waited out the backoff, one after another.
    function flush() {
        if (_outbox.length === 0 || api.rateLimited)
            return;
        const job = _outbox[0];
        _outbox = _outbox.slice(1);
        command(job.method, job.path, job.query, job.body, (ok, status, resp) => {
            Qt.callLater(commands.flush);
            return job.done ? job.done(ok, status, resp) : false;
        });
    }

    // Moves playback to `deviceId`. spotifyd takes the transfer but ignores
    // its `play: true` and lands paused, so resuming is a separate play
    // aimed at the device, sent once the transfer is accepted. done(ok)
    // follows the transfer itself.
    function transfer(deviceId, resume, quiet, done) {
        const play = resume !== undefined ? resume : (playback.isPlaying || !playback.track);
        command("PUT", "/me/player", {}, { // i18n: not text
            device_ids: [deviceId],
            play: play
        }, ok => {
            if (ok && play)
                commands.command("PUT", "/me/player/play", { // i18n: not text
                    device_id: deviceId
                }, null);
            if (ok && !quiet)
                commands.say(qsTrId("spotify.playerCommands.playingOnTheSelectedDevice"), "ok", "castConnected");
            if (done)
                done(ok);
            return false;
        });
        playback.hold();
    }

    Connections {
        target: commands.api

        function onBackoffEnded() {
            if (commands.noticeGlyph === "timerSand")
                commands.clearNotice();
            commands.flush();
        }
    }

    Timer {
        id: noticeTimer

        interval: 4200
        onTriggered: commands.notice = ""
    }

    DeviceLookup {
        id: lookup

        commands: commands
    }
}
