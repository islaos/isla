pragma Singleton

// Spotify service: Web API client, PKCE sign-in through the helper, playback state and library.

import QtQuick
import Quickshell
import Quickshell.Io
import "dev/mock-backend.js" as Mock

// Spotify Web API client for the island.
//
// Sign-in is Authorization Code with PKCE through setup/spotify_auth.py,
// which also refreshes tokens and is the only writer of the token file
// (0600). This singleton reads that file, calls api.spotify.com with
// XMLHttpRequest, keeps the playback state, and turns API objects into the
// flat rows the views draw. Only endpoints still open to Development Mode
// apps after the February 2026 changes are used.
//
// Polling runs only while `active` (a view is shown): playback state every
// 2 s, with the position interpolated between polls.
Singleton {
    id: root

    // ISLA_SPOTIFY_MOCK=1 swaps the network for dev/mock-backend.js.
    property bool mock: Quickshell.env("ISLA_SPOTIFY_MOCK") === "1"
    // In mock mode: unconfigured | signedOut | authorizing | ready
    property string mockAuth: "ready"
    // In mock mode: how long a GET takes, to see loading states.
    property int mockLatency: 160
    // Set by the view while it is shown; drives polling.
    property bool active: false

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/isla/spotify.json"
    readonly property string tokenPath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla/spotify-token.json"
    readonly property string helper: Quickshell.shellPath("apps/spotify/setup/spotify_auth.py")

    readonly property string clientId: mock ? "mock" : config.client_id.trim()
    readonly property int redirectPort: config.redirect_port
    readonly property string redirectUri: "http://127.0.0.1:" + redirectPort + "/callback"
    // Name of the Spotify Connect device to wake when nothing is active.
    readonly property string deviceName: config.device_name
    readonly property string settingsPath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla/spotify-settings.json"
    // When on, starting playback from Isla pulls it onto the Isla device
    // (spotifyd) even if another device (TV, phone, the official app) was
    // active. Pausing, skipping and seeking never move playback.
    readonly property bool playHere: settings.play_here
    readonly property bool deviceIsHere: device !== null && device.name === deviceName

    property var token: null
    property bool authorizing: false
    property string authError: ""
    property string authUrl: ""

    readonly property string authState: mock ? mockAuth
        : clientId === "" ? "unconfigured"
        : authorizing ? "authorizing"
        : token && token.refresh_token ? "ready" : "signedOut"
    readonly property bool ready: authState === "ready"

    property var me: null

    // Playback. `track` is { uri, id, title, artists, album, albumUri,
    // artistUri, image, durationMs } or null when nothing is loaded.
    property var track: null
    property bool isPlaying: false
    property bool shuffle: false
    // off | context | track
    property string repeat: "off"
    // { id, name, type, volume, supportsVolume } of the active device.
    property var device: null
    property int volume: 0
    property bool liked: false
    property string contextUri: ""
    property bool stateKnown: false
    readonly property bool hasTrack: track !== null

    property real progressBase: 0
    property real progressStamp: 0
    property real now: Date.now()
    readonly property real progressMs: track ? Math.max(0, Math.min(track.durationMs, progressBase + (isPlaying ? now - progressStamp : 0))) : 0

    property string notice: ""
    property bool noticeIsError: false

    property var _refreshWaiters: []
    property var _mockQueue: []
    property real _holdUntil: 0
    property real _backoffUntil: 0
    property bool _stateInFlight: false
    property bool _endFetched: false
    property int _pendingVolume: -1

    // ---------------------------------------------------------------- auth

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

    function logout() {
        if (mock) {
            mockAuth = "signedOut";
            return;
        }
        logoutProc.running = true;
        token = null;
        me = null;
        applyState(null);
    }

    function reloadConfig() {
        if (!mock)
            configFile.reload();
    }

    function readToken() {
        try {
            const parsed = JSON.parse(tokenFile.text());
            token = parsed && parsed.access_token ? parsed : null;
        } catch (e) {
            token = null;
        }
    }

    function refreshToken(ok, fail) {
        _refreshWaiters.push({ ok: ok, fail: fail });
        if (!refreshProc.running) {
            refreshProc.lastError = "";
            refreshProc.lastMessage = "";
            refreshProc.running = true;
        }
    }

    // ----------------------------------------------------------------- http

    function splitUrl(url) {
        const base = "https://api.spotify.com/v1";
        let rest = url.indexOf(base) === 0 ? url.substring(base.length) : url;
        const query = {};
        const at = rest.indexOf("?");
        if (at >= 0) {
            for (const pair of rest.substring(at + 1).split("&")) {
                if (pair === "")
                    continue;
                const eq = pair.indexOf("=");
                query[decodeURIComponent(pair.substring(0, eq))] = decodeURIComponent(pair.substring(eq + 1).replace(/\+/g, " "));
            }
            rest = rest.substring(0, at);
        }
        return { path: rest, query: query };
    }

    function errorText(status, body) {
        const e = body && body.error;
        if (status === 0)
            return "Spotify is unreachable. Check the connection.";
        if (e && e.reason === "PREMIUM_REQUIRED")
            return "Playback control needs Spotify Premium.";
        if (e && e.reason === "NO_ACTIVE_DEVICE")
            return "No Spotify device is playing.";
        if (status === 429)
            return "Spotify is rate limiting Isla. Try again in a moment.";
        if (e && e.message)
            return "Spotify: " + e.message;
        return "Spotify answered " + status + ".";
    }

    // cb(status, body, errorMessage). `path` may be a full API URL (paging).
    function request(method, path, opts, cb) {
        opts = opts || {};
        cb = cb || function () {};
        const split = splitUrl(path);
        const query = Object.assign({}, split.query, opts.query || {});

        if (mock) {
            _mockQueue.push({
                due: Date.now() + (method === "GET" ? mockLatency : 60),
                run: () => {
                    const r = Mock.handle(method, split.path, query, opts.body || null);
                    cb(r.status, r.body, r.status >= 400 ? errorText(r.status, r.body) : "");
                }
            });
            mockTimer.start();
            return;
        }
        if (!token) {
            cb(401, null, "Not signed in to Spotify.");
            return;
        }
        if (!opts.retried && Date.now() / 1000 > (token.expires_at || 0) - 30) {
            refreshToken(() => request(method, path, Object.assign({}, opts, { retried: true }), cb), err => cb(401, null, err));
            return;
        }

        const params = Object.keys(query).map(k => encodeURIComponent(k) + "=" + encodeURIComponent(query[k])).join("&");
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let body = null;
            if (xhr.responseText) {
                try {
                    body = JSON.parse(xhr.responseText);
                } catch (e) {
                    body = null;
                }
            }
            const status = xhr.status;
            if (status === 401 && !opts.retried) {
                refreshToken(() => request(method, path, Object.assign({}, opts, { retried: true }), cb), err => cb(401, body, err));
                return;
            }
            if (status === 429) {
                const after = parseInt(xhr.getResponseHeader("Retry-After") || "5");
                root._backoffUntil = Date.now() + Math.max(1, after) * 1000;
            }
            cb(status, body, status >= 200 && status < 300 ? "" : errorText(status, body));
        };
        xhr.open(method, "https://api.spotify.com/v1" + split.path + (params ? "?" + params : ""));
        xhr.setRequestHeader("Authorization", "Bearer " + token.access_token);
        if (opts.body) {
            xhr.setRequestHeader("Content-Type", "application/json");
            xhr.send(JSON.stringify(opts.body));
        } else {
            xhr.send();
        }
    }

    function say(text, isError) {
        notice = text;
        noticeIsError = isError === true;
        noticeTimer.restart();
    }

    // -------------------------------------------------------------- playback

    function formatTime(ms) {
        const total = Math.max(0, Math.floor(ms / 1000));
        const h = Math.floor(total / 3600);
        const m = Math.floor(total / 60) % 60;
        const s = String(total % 60).padStart(2, "0");
        return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + s : m + ":" + s;
    }

    function imageOf(list, size) {
        if (!list || list.length === 0)
            return "";
        let best = list[0];
        for (const img of list)
            if (img.width && img.width >= size && (!best.width || img.width < best.width))
                best = img;
        return best.url || "";
    }

    function artistsOf(item) {
        if (item.artists)
            return item.artists.map(a => a.name).join(", ");
        if (item.show)
            return item.show.name;
        return "";
    }

    function normalizeItem(item) {
        if (!item)
            return null;
        const album = item.album || null;
        return {
            uri: item.uri,
            id: item.id,
            title: item.name,
            artists: artistsOf(item),
            album: album ? album.name : (item.show ? item.show.name : ""),
            albumUri: album ? album.uri : "",
            albumId: album ? album.id : "",
            artistUri: item.artists && item.artists.length > 0 ? item.artists[0].uri : "",
            image: imageOf(album ? album.images : item.images, 300),
            durationMs: item.duration_ms || 0
        };
    }

    function applyState(s) {
        stateKnown = true;
        if (!s) {
            track = null;
            isPlaying = false;
            device = null;
            contextUri = "";
            return;
        }
        const previous = track ? track.uri : "";
        track = normalizeItem(s.item);
        device = s.device ? {
            id: s.device.id,
            name: s.device.name,
            type: s.device.type,
            volume: s.device.volume_percent || 0,
            supportsVolume: s.device.supports_volume !== false
        } : null;
        contextUri = s.context ? s.context.uri : "";
        const changed = track && track.uri !== previous;
        // Right after a command the API still reports the old state for a
        // moment; keep the optimistic values unless the track moved.
        if (Date.now() > _holdUntil || changed) {
            isPlaying = s.is_playing === true;
            shuffle = s.shuffle_state === true;
            repeat = s.repeat_state || "off";
            progressBase = s.progress_ms || 0;
            progressStamp = Date.now();
            now = progressStamp;
            if (device && _pendingVolume < 0)
                volume = device.volume;
        }
        _endFetched = false;
        if (changed)
            checkLiked();
    }

    function fetchState() {
        if (!ready || _stateInFlight || Date.now() < _backoffUntil)
            return;
        _stateInFlight = true;
        request("GET", "/me/player", { query: { additional_types: "episode" } }, (status, body) => {
            _stateInFlight = false;
            if (status === 204 || (status === 200 && !body))
                applyState(null);
            else if (status === 200)
                applyState(body);
        });
    }

    function fetchMe() {
        if (me || !ready)
            return;
        request("GET", "/me", {}, (status, body) => {
            if (status === 200 && body)
                me = { id: body.id, name: body.display_name || body.id };
        });
    }

    function checkLiked() {
        if (!track || track.uri.indexOf("spotify:track:") !== 0) {
            liked = false;
            return;
        }
        const uri = track.uri;
        request("GET", "/me/library/contains", { query: { uris: uri } }, (status, body) => {
            if (status === 200 && Array.isArray(body) && track && track.uri === uri)
                liked = body[0] === true;
        });
    }

    function hold() {
        _holdUntil = Date.now() + 1600;
        refetch.restart();
    }

    // Calls the wanted Connect device back with its id: the active one, the
    // configured `device_name`, or any unrestricted device.
    function withDevice(cb) {
        request("GET", "/me/player/devices", {}, (status, body) => {
            const list = (body && body.devices) || [];
            const pick = list.find(d => d.is_active && !d.is_restricted)
                || list.find(d => d.name === root.deviceName && !d.is_restricted)
                || list.find(d => !d.is_restricted);
            if (!pick) {
                say(status === 200 ? "No device online. Start spotifyd or open Spotify elsewhere." : errorText(status, body), true);
                return;
            }
            cb(pick.id);
        });
    }

    // Calls back with the id of this machine's Connect device (`device_name`).
    function withHere(cb) {
        request("GET", "/me/player/devices", {}, (status, body) => {
            const list = (body && body.devices) || [];
            const here = list.find(d => d.name === root.deviceName && !d.is_restricted);
            if (!here) {
                say(status === 200 ? "\u201c" + root.deviceName + "\u201d is offline. Is spotifyd running?" : errorText(status, body), true);
                return;
            }
            cb(here.id);
        });
    }

    function setPlayHere(on) {
        settings.play_here = on;
        settingsFile.writeAdapter();
        if (on && device && !deviceIsHere && isPlaying)
            withHere(id => transfer(id, true));
    }

    // Sends a player command; when Spotify says no device is active, wakes
    // one and sends it again targeted at that device.
    function command(method, path, query, body, done) {
        query = query || {};
        request(method, path, { query: query, body: body }, (status, resp, err) => {
            const reason = resp && resp.error ? resp.error.reason : "";
            if (status === 404 && reason === "NO_ACTIVE_DEVICE" && !query.device_id) {
                withDevice(id => command(method, path, Object.assign({}, query, { device_id: id }), body, done));
                return;
            }
            const ok = status >= 200 && status < 300;
            if (!ok && !(done && done(false, status, resp)))
                say(err, true);
            if (ok && done)
                done(true, status, resp);
            refetch.restart();
        });
    }

    function togglePlay() {
        if (!ready)
            return;
        if (!device || !track || (!isPlaying && playHere && !deviceIsHere)) {
            // Nothing active, or paused elsewhere while "play here" is on:
            // move playback to the device and resume where Spotify left off.
            (playHere ? withHere : withDevice)(id => transfer(id, true, true));
            hold();
            return;
        }
        const playing = !isPlaying;
        progressBase = progressMs;
        progressStamp = Date.now();
        now = progressStamp;
        isPlaying = playing;
        hold();
        command("PUT", playing ? "/me/player/play" : "/me/player/pause", {}, null);
    }

    function next() {
        if (!ready)
            return;
        progressBase = 0;
        progressStamp = Date.now();
        command("POST", "/me/player/next", {}, null);
        hold();
    }

    function previous() {
        if (!ready)
            return;
        command("POST", "/me/player/previous", {}, null);
        hold();
    }

    function seek(ms) {
        if (!track)
            return;
        const target = Math.round(Math.max(0, Math.min(track.durationMs - 500, ms)));
        progressBase = target;
        progressStamp = Date.now();
        now = progressStamp;
        hold();
        command("PUT", "/me/player/seek", { position_ms: target }, null);
    }

    function seekBy(deltaMs) {
        seek(progressMs + deltaMs);
    }

    function setVolume(percent) {
        if (!device || !device.supportsVolume)
            return;
        volume = Math.round(Math.max(0, Math.min(100, percent)));
        _pendingVolume = volume;
        volumeDebounce.restart();
    }

    function toggleShuffle() {
        if (!ready)
            return;
        shuffle = !shuffle;
        hold();
        command("PUT", "/me/player/shuffle", { state: shuffle }, null);
    }

    function cycleRepeat() {
        if (!ready)
            return;
        repeat = repeat === "off" ? "context" : repeat === "context" ? "track" : "off";
        hold();
        command("PUT", "/me/player/repeat", { state: repeat }, null);
    }

    function toggleLike() {
        if (!track || track.uri.indexOf("spotify:track:") !== 0)
            return;
        const want = !liked;
        liked = want;
        request(want ? "PUT" : "DELETE", "/me/library", { query: { uris: track.uri } }, (status, body, err) => {
            if (status >= 300) {
                liked = !want;
                say(err, true);
            }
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
        const go = deviceId => command("PUT", "/me/player/play", deviceId ? { device_id: deviceId } : {}, body, (ok, status, resp) => {
            const reason = resp && resp.error ? resp.error.reason : "";
            if (ok || !spec.fallback || (status !== 400 && status !== 404) || reason === "NO_ACTIVE_DEVICE")
                return false;
            play(spec.fallback);
            return true;
        });
        isPlaying = true;
        hold();
        if (playHere && !deviceIsHere)
            withHere(go);
        else if (device)
            go("");
        else
            withDevice(go);
    }

    // The Spotify URI a link names: spotify:track:<id> (also the
    // spotify://track/<id> and spotify:user:<name>:playlist:<id> forms) or
    // https://open.spotify.com/[intl-xx/]track/<id>; "" for anything that
    // is not a track, episode, album, playlist, artist or show.
    function uriOf(link) {
        const s = String(link).trim();
        const m = /^spotify:(?:\/\/)?([^?#]*)/i.exec(s) || /^https?:\/\/open\.spotify\.com\/(?:intl-[a-z-]+\/)?([^?#]*)/i.exec(s);
        if (!m)
            return "";
        let parts = m[1].split(/[:/]/).filter(p => p !== "");
        if (parts.length >= 4 && parts[0] === "user" && parts[2] === "playlist")
            parts = parts.slice(2);
        const kind = (parts[0] || "").toLowerCase();
        const id = parts[1] || "";
        if (!["track", "episode", "album", "playlist", "artist", "show"].includes(kind) || !/^[A-Za-z0-9]+$/.test(id))
            return "";
        return "spotify:" + kind + ":" + id;
    }

    // Plays what a link names (see uriOf): a track or an episode alone, an
    // album, playlist, artist or show as the context. Returns "playing",
    // "signed-out" (nothing played) or "unsupported".
    function openUri(link) {
        const uri = uriOf(link);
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
        command("POST", "/me/player/queue", { uri: row.uri }, null, ok => {
            if (ok)
                say("Added \u201c" + row.title + "\u201d to the queue");
            return false;
        });
    }

    // No API jumps into the queue, so skip forward one track at a time.
    function skipTo(count) {
        if (count <= 0)
            return;
        command("POST", "/me/player/next", {}, null, ok => {
            if (ok && count > 1)
                skipTo(count - 1);
            return false;
        });
        hold();
    }

    // Moves playback to `deviceId`. spotifyd takes the transfer but ignores
    // its `play: true` and lands paused, so resuming is a separate play
    // aimed at the device, sent once the transfer is accepted.
    function transfer(deviceId, resume, quiet) {
        const play = resume !== undefined ? resume : (isPlaying || !track);
        command("PUT", "/me/player", {}, { device_ids: [deviceId], play: play }, ok => {
            if (ok && play)
                command("PUT", "/me/player/play", { device_id: deviceId }, null);
            if (ok && !quiet)
                say("Playing on the selected device");
            return false;
        });
        hold();
    }

    // Does what Enter on a row means: play it, jump to it in the queue, or
    // move playback to that device. Returns false when the row has no action.
    function activate(row) {
        if (!row || !row.play)
            return false;
        if (row.play.skip !== undefined)
            skipTo(row.play.skip);
        else if (row.play.device !== undefined)
            transfer(row.play.device);
        else
            play(row.play);
        return true;
    }

    // ------------------------------------------------------------------ rows

    // Every list in the view is an array of rows:
    // { kind: track|album|artist|playlist|device|header, key, title,
    //   subtitle, image, meta, uri, play, open, queueable, current }
    function trackRow(t, play, fallbackImage) {
        return {
            kind: "track",
            key: t.uri,
            uri: t.uri,
            title: t.name,
            subtitle: artistsOf(t),
            image: t.album ? imageOf(t.album.images, 64) : (fallbackImage || ""),
            meta: formatTime(t.duration_ms || 0),
            play: play,
            open: null,
            queueable: true
        };
    }

    function albumRow(a) {
        const year = a.release_date ? a.release_date.substring(0, 4) : "";
        return {
            kind: "album",
            key: a.uri,
            uri: a.uri,
            title: a.name,
            subtitle: (a.album_type === "single" ? "Single by " : "Album by ") + (a.artists || []).map(x => x.name).join(", "),
            image: imageOf(a.images, 64),
            meta: year,
            play: { context_uri: a.uri },
            open: { kind: "album", id: a.id, title: a.name, image: imageOf(a.images, 64), uri: a.uri }
        };
    }

    function artistRow(a) {
        return {
            kind: "artist",
            key: a.uri,
            uri: a.uri,
            title: a.name,
            subtitle: "Artist",
            image: imageOf(a.images, 64),
            meta: "",
            play: { context_uri: a.uri },
            open: { kind: "artist", id: a.id, title: a.name, uri: a.uri }
        };
    }

    function playlistRow(p) {
        const total = p.items ? p.items.total : (p.tracks ? p.tracks.total : 0);
        const owner = p.owner ? (p.owner.display_name || p.owner.id) : "";
        // Spotify only lists the songs of playlists you own or collaborate on.
        const readable = p.collaborative || (me !== null && p.owner && p.owner.id === me.id);
        return {
            kind: "playlist",
            key: p.uri,
            uri: p.uri,
            title: p.name,
            subtitle: "Playlist by " + owner,
            image: imageOf(p.images, 64),
            meta: total === 1 ? "1 song" : total + " songs",
            play: total > 0 || !readable ? { context_uri: p.uri } : null,
            open: readable ? { kind: "playlist", id: p.id, title: p.name, uri: p.uri, image: imageOf(p.images, 64) } : null
        };
    }

    function header(title) {
        return { kind: "header", key: "h:" + title, title: title };
    }

    // Plays a run of tracks as a list: Enter on row i starts there and the
    // rest of the list follows.
    function listPlay(uris, index) {
        return { uris: uris.slice(index, index + 100), offset: { position: 0 } };
    }

    function trackRows(items, playFor, fallbackImage) {
        const list = items.filter(t => t && t.uri);
        return list.map((t, i) => trackRow(t, playFor(t, i, list), fallbackImage));
    }

    // Loads a page of rows. kind: recent | search | playlists | liked |
    // queue | devices | playlist | album | artist. cb({ rows, next, error }).
    function load(kind, arg, cb) {
        const fail = (status, body, err) => cb({ rows: [], next: "", error: err || errorText(status, body) });
        if (kind === "search") {
            request("GET", "/search", { query: { q: arg, type: "track,artist,album,playlist", limit: 5 } }, (status, body, err) => {
                if (status !== 200)
                    return fail(status, body, err);
                const rows = [];
                const songs = ((body.tracks && body.tracks.items) || []).filter(t => t);
                const uris = songs.map(t => t.uri);
                if (songs.length > 0)
                    rows.push(header("Songs"), ...songs.map((t, i) => trackRow(t, listPlay(uris, i))));
                const artists = ((body.artists && body.artists.items) || []).filter(a => a).slice(0, 3);
                if (artists.length > 0)
                    rows.push(header("Artists"), ...artists.map(artistRow));
                const albums = ((body.albums && body.albums.items) || []).filter(a => a).slice(0, 4);
                if (albums.length > 0)
                    rows.push(header("Albums"), ...albums.map(albumRow));
                const lists = ((body.playlists && body.playlists.items) || []).filter(p => p).slice(0, 4);
                if (lists.length > 0)
                    rows.push(header("Playlists"), ...lists.map(playlistRow));
                cb({ rows: rows, next: "", error: "" });
            });
        } else if (kind === "recent") {
            request("GET", "/me/player/recently-played", { query: { limit: 30 } }, (status, body, err) => {
                if (status !== 200)
                    return fail(status, body, err);
                const seen = {};
                const list = (body.items || []).map(i => i.track).filter(t => t && !seen[t.uri] && (seen[t.uri] = true));
                const uris = list.map(t => t.uri);
                cb({ rows: list.length > 0 ? [header("Recently played"), ...trackRows(list, (t, i) => listPlay(uris, i))] : [], next: "", error: "" });
            });
        } else if (kind === "playlists") {
            pageOf("/me/playlists", { limit: 50 }, body => (body.items || []).filter(p => p).map(playlistRow), cb);
        } else if (kind === "liked") {
            const owner = me ? me.id : "";
            pageOf("/me/tracks", { limit: 50 }, body => {
                const list = (body.items || []).map(i => i.track).filter(t => t);
                const offset = body.offset || 0;
                return list.map(t => trackRow(t, {
                    context_uri: "spotify:user:" + owner + ":collection",
                    offset: { uri: t.uri },
                    // Older accounts reject the collection context; the
                    // loaded songs as a plain list still play.
                    fallback: listPlay(list.map(x => x.uri), list.indexOf(t))
                }));
            }, cb);
        } else if (kind === "queue") {
            request("GET", "/me/player/queue", {}, (status, body, err) => {
                if (status !== 200)
                    return fail(status, body, err);
                const rows = [];
                if (body.currently_playing) {
                    const cur = trackRow(body.currently_playing, null);
                    cur.queueable = false;
                    rows.push(header("Now playing"), cur);
                }
                const upcoming = (body.queue || []).filter(t => t);
                if (upcoming.length > 0) {
                    rows.push(header("Next up"));
                    upcoming.forEach((t, i) => {
                        const row = trackRow(t, { skip: i + 1 });
                        row.key = t.uri + "#" + i;
                        rows.push(row);
                    });
                }
                cb({ rows: rows, next: "", error: "" });
            });
        } else if (kind === "devices") {
            request("GET", "/me/player/devices", {}, (status, body, err) => {
                if (status !== 200)
                    return fail(status, body, err);
                cb({ rows: (body.devices || []).map(d => ({
                    kind: "device",
                    key: "d:" + d.id,
                    deviceId: d.id,
                    title: d.name,
                    subtitle: d.is_active ? "Playing here" : (d.is_restricted ? "Can't be controlled" : d.type),
                    meta: d.supports_volume && d.volume_percent !== null ? d.volume_percent + "%" : "",
                    image: "",
                    deviceType: d.type,
                    active: d.is_active,
                    play: d.is_restricted || d.is_active ? null : { device: d.id }
                })), next: "", error: "" });
            });
        } else if (kind === "playlist") {
            const uri = "spotify:playlist:" + arg.id;
            pageOf("/playlists/" + arg.id + "/items", { limit: 50, additional_types: "episode" }, body => {
                const list = (body.items || []).map(i => i.item || i.track).filter(t => t && t.uri);
                return list.map(t => trackRow(t, { context_uri: uri, offset: { uri: t.uri } }));
            }, cb);
        } else if (kind === "album") {
            pageOf("/albums/" + arg.id + "/tracks", { limit: 50 }, body => {
                const list = (body.items || []).filter(t => t && t.uri);
                return list.map(t => trackRow(t, { context_uri: arg.uri, offset: { uri: t.uri } }, arg.image));
            }, cb);
        } else if (kind === "artist") {
            pageOf("/artists/" + arg.id + "/albums", { limit: 20, include_groups: "album,single" }, body => (body.items || []).filter(a => a).map(albumRow), cb);
        }
    }

    function pageOf(path, query, toRows, cb) {
        request("GET", path, { query: query }, (status, body, err) => {
            if (status !== 200)
                return cb({ rows: [], next: "", error: err });
            cb({ rows: toRows(body), next: body.next || "", error: "" });
        });
    }

    // Follows a page's `next` URL; same callback shape as load().
    function loadMore(kind, arg, url, cb) {
        const owner = me ? me.id : "";
        const mapper = {
            playlists: body => (body.items || []).filter(p => p).map(playlistRow),
            liked: body => {
                const list = (body.items || []).map(i => i.track).filter(t => t);
                return list.map(t => trackRow(t, {
                    context_uri: "spotify:user:" + owner + ":collection",
                    offset: { uri: t.uri },
                    fallback: listPlay(list.map(x => x.uri), list.indexOf(t))
                }));
            },
            playlist: body => (body.items || []).map(i => i.item || i.track).filter(t => t && t.uri).map(t => trackRow(t, { context_uri: "spotify:playlist:" + arg.id, offset: { uri: t.uri } })),
            album: body => (body.items || []).filter(t => t && t.uri).map(t => trackRow(t, { context_uri: arg.uri, offset: { uri: t.uri } }, arg.image)),
            artist: body => (body.items || []).filter(a => a).map(albumRow)
        }[kind];
        if (mapper)
            pageOf(url, {}, mapper, cb);
    }

    // Harness hook: switch the mock account situation and refetch.
    function setMockScenario(name) {
        Mock.setScenario(name);
        fetchState();
    }

    onReadyChanged: {
        if (ready) {
            fetchMe();
            if (active)
                fetchState();
        }
    }
    onActiveChanged: {
        if (active) {
            reloadConfig();
            fetchMe();
            fetchState();
        }
    }

    // ------------------------------------------------------------- plumbing

    FileView {
        id: configFile

        path: root.mock ? "" : root.configPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: config

            property string client_id: ""
            property int redirect_port: 8974
            property string device_name: "Isla"
        }
    }

    FileView {
        id: settingsFile

        path: root.mock ? "" : root.settingsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: settings

            property bool play_here: true
        }
    }

    FileView {
        id: tokenFile

        path: root.mock ? "" : root.tokenPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readToken()
        onLoadFailed: root.token = null
    }

    Process {
        id: loginProc

        command: ["python3", root.helper, "login", "--client-id", root.clientId, "--port", String(root.redirectPort), "--token-file", root.tokenPath]
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (msg.event === "url") {
                    root.authUrl = msg.url;
                    Qt.openUrlExternally(msg.url);
                } else if (msg.event === "error") {
                    root.authError = msg.message;
                }
            }
        }
        onExited: (code, status) => {
            tokenFile.reload();
            tokenFile.waitForJob();
            root.readToken();
            root.authorizing = false;
            if (code !== 0 && root.authError === "" && root.token === null)
                root.authError = "Sign-in stopped before Spotify answered.";
        }
    }

    Process {
        id: refreshProc

        property string lastError: ""
        property string lastMessage: ""

        command: ["python3", root.helper, "refresh", "--client-id", root.clientId, "--token-file", root.tokenPath]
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
        onExited: (code, status) => {
            tokenFile.reload();
            tokenFile.waitForJob();
            root.readToken();
            const waiters = root._refreshWaiters;
            root._refreshWaiters = [];
            if (code === 0 && root.token) {
                waiters.forEach(w => w.ok());
                return;
            }
            const message = refreshProc.lastMessage || "Couldn't refresh the Spotify sign-in.";
            // A revoked or unknown grant can't recover: sign out cleanly.
            if (code === 2) {
                root.authError = "Spotify signed Isla out: " + message;
                root.token = null;
                logoutProc.running = true;
            }
            waiters.forEach(w => w.fail(message));
        }
    }

    Process {
        id: logoutProc

        command: ["python3", root.helper, "logout", "--token-file", root.tokenPath]
    }

    Timer {
        id: mockTimer

        interval: 20
        repeat: true
        onTriggered: {
            const due = [];
            const later = [];
            for (const job of root._mockQueue)
                (job.due <= Date.now() ? due : later).push(job);
            root._mockQueue = later;
            if (later.length === 0)
                stop();
            due.forEach(job => job.run());
        }
    }

    Timer {
        id: poll

        interval: 2000
        repeat: true
        running: root.active && root.ready
        onTriggered: root.fetchState()
    }

    Timer {
        id: refetch

        interval: 450
        onTriggered: root.fetchState()
    }

    Timer {
        id: volumeDebounce

        interval: 220
        onTriggered: {
            const value = root._pendingVolume;
            root.command("PUT", "/me/player/volume", { volume_percent: value }, null, () => {
                if (root._pendingVolume === value)
                    root._pendingVolume = -1;
                return false;
            });
        }
    }

    Timer {
        id: noticeTimer

        interval: 4200
        onTriggered: root.notice = ""
    }

    // Moves the interpolated position, and asks for the next track's state
    // as soon as the current one should have ended.
    FrameAnimation {
        running: root.active && root.isPlaying && root.track !== null
        onTriggered: {
            root.now = Date.now();
            if (!root._endFetched && root.track && root.progressMs >= root.track.durationMs) {
                root._endFetched = true;
                refetch.restart();
            }
        }
    }
}
