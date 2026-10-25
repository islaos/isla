// Dev control of Spotify in mock mode: the registered SpotifyView hosts, mock store patches and the state dump.
.pragma library
.import "../mock-backend.js" as Mock
.import "../mock/objects.js" as Objects
.import "../../service/rows.js" as Rows

// One instance per engine (a library script), shared by every
// SpotifyDevHook: each host registers its SpotifyView with how to open and
// close it; the IPC (SpotifyDevIpc) acts on the view on screen, else on the
// preferred host (DP-2 in the sandbox). The Spotify and Theme singletons
// are passed in, since library scripts cannot see QML types.

// name -> { view, open(), close(), isOpen() }
var hosts = {};
// The host open() uses: set by openOn(), else DP-2, else the first one.
var preferred = "";

// Registers a host; true when it is the first, which then serves the IPC.
function register(name, host) {
    var first = Object.keys(hosts).length === 0;
    hosts[name] = host;
    return first;
}

function unregister(name) {
    delete hosts[name];
}

function preferredHost() {
    var names = Object.keys(hosts);
    return hosts[preferred] || hosts["DP-2"] || (names.length ? hosts[names[0]] : null);
}

// The mock's library for every fresh store (ISLA_SPOTIFY_MOCK_LIBRARY, read by the hook).
function setLibrary(mode) {
    Mock.setLibrary(mode);
}

function setPreferred(name) {
    preferred = name;
}

// The host whose view is on screen, else the preferred one.
function host() {
    var names = Object.keys(hosts);
    for (var i = 0; i < names.length; i++)
        if (hosts[names[i]].isOpen())
            return hosts[names[i]];
    return preferredHost();
}

function view() {
    var h = host();
    return h ? h.view : null;
}

// Calls `name` on `target` when it has that function (the client areas land
// in parallel; on the base some do not exist yet). True when called.
function call(target, name, args) {
    if (!target || typeof target[name] !== "function")
        return false;
    target[name].apply(target, args || []);
    return true;
}

// What an IPC call that may be missing on this branch prints.
function answer(called) {
    return called ? "ok" : "missing";
}

function setIfPresent(target, name, value) {
    if (typeof target[name] !== "undefined")
        target[name] = value;
}

// Isla's own "Queued by you" list lives in the client (the queue area's
// QueueStore), not in the Web API: seed it with track rows.
function seedQueue(spotify, ids) {
    var rows = ids.map(Objects.item).filter(function (t) { return t; }).map(function (t) {
        return Rows.trackRow(t, { uris: [t.uri] });
    });
    call(spotify, "setMockQueue", [rows]);
}

// Merges store fields into the mock (mock/player-state.js lists them),
// mirrors the ones the client keeps itself, then refetches.
function apply(spotify, patch) {
    if (patch.auth !== undefined)
        spotify.mockAuth = patch.auth;
    if (patch.authError !== undefined)
        setIfPresent(spotify, "mockAuthError", patch.authError);
    if (patch.authReason !== undefined)
        setIfPresent(spotify, "mockAuthReason", patch.authReason);
    if (patch.latency !== undefined)
        spotify.mockLatency = patch.latency;
    if (patch.queue && patch.queue.fromYou)
        seedQueue(spotify, patch.queue.fromYou);
    spotify.setMockScenario(JSON.stringify(patch), patch.stateKnown === false);
    call(spotify, "refreshDevices");
}

// Every scene's start: a fresh store, signed in, default motion and settings.
function reset(spotify, theme) {
    spotify.setMockScenario("playing", false);
    spotify.mockAuth = "ready";
    setIfPresent(spotify, "mockAuthError", "");
    setIfPresent(spotify, "mockAuthReason", "");
    spotify.mockLatency = 160;
    theme.reducedMotion = false;
    call(spotify, "setMockLyrics", ["ok"]);
    call(spotify, "setLyricStrip", [true]);
    call(view(), "openDevices", [false]);
    seedQueue(spotify, Mock.state().queue.fromYou);
    call(spotify, "refreshDevices");
    // Every scene starts from Spotify's answers on an empty Home, not from a
    // page or a query the last scene left.
    Object.keys(hosts).forEach(function (name) {
        var b = hosts[name].view ? hosts[name].view.browserView : null;
        if (b && b.pageCache !== undefined)
            b.pageCache = {};
        call(b, "reset", ["home"]);
    });
}

function mockState() {
    return Mock.state();
}

function browserState(b) {
    if (!b)
        return null;
    var page = b.page;
    var list = b.list;
    return {
        section: b.section, filter: b.filter === undefined ? null : b.filter, depth: b.depth, query: b.query, inField: b.inField,
        selected: b.selected, selectedTitle: b.selectedRow ? b.selectedRow.title : "", rows: b.rows ? b.rows.length : 0,
        scrollY: list ? Math.round(list.offset()) : 0, first: list ? list.first : 0, last: list ? list.last : 0,
        key: list && list.window ? list.window.key : "", bones: b.rows ? b.rows.filter(function (r) { return r.kind === "bone"; }).length : 0,
        page: page ? { kind: page.kind, title: page.title, loading: page.loading, error: page.error, sort: page.sort, total: page.total, progress: page.progress } : null
    };
}

function trackState(t) {
    return t ? { id: t.id, title: t.title, artists: t.artists, album: t.album, image: t.image, durationMs: t.durationMs, kind: t.kind || null } : null;
}

function viewState(v) {
    return {
        mode: v ? v.mode : null, size: v ? [Math.round(v.preferredWidth), Math.round(v.preferredHeight)] : null,
        radius: v ? v.outerRadius : null, devicesOpen: v && v.devicesOpen !== undefined ? v.devicesOpen : null,
        browser: browserState(v ? v.browserView : null)
    };
}

// The client's state as the views see it, plus the mock store.
function state(s, theme) {
    var names = Object.keys(hosts);
    var lyrics = s.lyrics || {};
    return Object.assign(viewState(view()), {
        hosts: names, open: names.filter(function (n) { return hosts[n].isOpen(); }), reduced: theme.reducedMotion,
        auth: s.authState, authReason: s.authReason, authError: s.authError, online: s.online, premium: s.premium,
        rateLimited: s.rateLimited, stateKnown: s.stateKnown, track: trackState(s.track), playing: s.isPlaying,
        progress: Math.round(s.clock ? s.clock.progressMs() : s.elapsedSec * 1000), shuffle: s.shuffle, repeat: s.repeat, volume: s.volume, muted: s.muted, liked: s.liked,
        device: s.device ? s.device.name : null, devices: (s.devices || []).length, context: s.contextUri, notice: s.notice,
        noticeKind: s.noticeKind, lyrics: lyrics.state || null, currentLine: s.currentLine,
        queuedByYou: (s.queuedByYou || []).length, mock: mockState()
    });
}
