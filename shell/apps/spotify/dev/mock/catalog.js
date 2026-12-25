// Mock Spotify fixtures, ported from the design mock's data.js: artists, albums, the show, playlists, the library, history.
.pragma library

// The design mock (isla-mocks spotify-final, assets/js/data.js) is the source
// of every name, id and duration here: track ids are `<album id>-<number>`,
// so frames of the real client match the mock's shots. Invented names only.
// Covers are the mock's generated drawings, rendered to covers/ by
// render-covers.js. Objects in Spotify's JSON shapes are built by objects.js.

var artists = {
    mare: { id: "mare", name: "Maré Alta", genres: ["MPB", "indie"], tone: "#2b6f7a" },
    lumen: { id: "lumen", name: "Lumen Drift", genres: ["synthwave", "dream pop"], tone: "#8a3a6a" },
    pines: { id: "pines", name: "Hollow Pines", genres: ["folk", "ambient"], tone: "#5d6f66" },
    vera: { id: "vera", name: "Vera Sol", genres: ["bossa", "pop"], tone: "#c48a1e" },
    calangos: { id: "calangos", name: "Os Calangos", genres: ["rock regional"], tone: "#a4472a" },
    nadia: { id: "nadia", name: "Nadia Kroll", genres: ["art pop"], tone: "#33498c" },
    ciranda: { id: "ciranda", name: "Ciranda Elétrica", genres: ["eletrônica"], tone: "#1f6b57" },
};

// tracks: [title, minutes, seconds].
var albumDefs = [
    {
        id: "correnteza",
        name: "Correnteza",
        artist: "mare",
        year: 2024,
        type: "album",
        tracks: [
            ["Sal na Pele", 4, 12],
            ["Correnteza", 5, 3],
            ["Farol Apagado", 3, 47],
            ["Ventania", 4, 31],
            ["Noite de Maré", 6, 2],
            ["Água Parada", 3, 18],
            ["Volta", 4, 55],
        ],
    },
    {
        id: "neon-coast",
        name: "Neon Coast",
        artist: "lumen",
        year: 2023,
        type: "album",
        tracks: [
            ["Glass Horizon", 4, 44],
            ["Afterglow Avenue", 3, 58],
            ["Static Bloom", 5, 12],
            ["Night Ferry", 4, 6],
            ["Low Tide Radio", 3, 39],
            ["Paper Lanterns", 5, 1],
            ["Coastline", 6, 9],
        ],
    },
    {
        id: "quiet-weather",
        name: "Quiet Weather",
        artist: "pines",
        year: 2019,
        type: "album",
        tracks: [
            ["Fog Line", 4, 40],
            ["Cedar", 3, 52],
            ["Quiet Weather", 5, 15],
            ["Lantern Hill", 4, 8],
            ["Moss", 4, 50],
        ],
    },
    {
        id: "girassol",
        name: "Girassol",
        artist: "vera",
        year: 2022,
        type: "album",
        tracks: [
            ["Girassol", 3, 21],
            ["Café Frio", 2, 58],
            ["Varanda", 4, 10],
            ["Domingo Lento", 3, 45],
            ["Quintal", 5, 7],
        ],
    },
    {
        id: "signal-park",
        name: "Signal Park",
        artist: "lumen",
        year: 2020,
        type: "album",
        tracks: [
            ["Neon Rain", 5, 20],
            ["Arcade Heart", 3, 27],
            ["Soft Machine", 4, 58],
            ["Late Bloomer", 3, 44],
        ],
    },
    {
        id: "cerrado",
        name: "Cerrado",
        artist: "calangos",
        year: 2021,
        type: "album",
        tracks: [
            ["Poeira Vermelha", 3, 33],
            ["Pequi", 2, 49],
            ["Seca", 4, 20],
            ["Ipê Roxo", 3, 57],
        ],
    },
    {
        id: "paper-satellites",
        name: "Paper Satellites",
        artist: "nadia",
        year: 2025,
        type: "album",
        tracks: [
            ["Orbit Song", 3, 44],
            ["Paper Satellites", 4, 18],
            ["Weightless", 3, 2],
            ["Signal Lost", 5, 27],
        ],
    },
    { id: "faisca", name: "Faísca", artist: "ciranda", year: 2026, type: "single", tracks: [["Faísca", 2, 44]] },
    {
        id: "mare-cheia",
        name: "Maré Cheia",
        artist: "mare",
        year: 2025,
        type: "single",
        tracks: [["Maré Cheia", 3, 26]],
    },
];

// A feature, so artist lines with two names exist.
var features = { "neon-coast-4": ["lumen", "nadia"] };

var show = {
    id: "varanda",
    name: "Conversa de Varanda",
    publisher: "Estúdio Quintal",
    tone: "#7a5532",
    description: "Conversas sem pressa sobre som, cidade e memória.",
};

var episodes = [
    {
        id: "varanda-112",
        name: "Ep. 112: O som das cidades",
        durationMs: (48 * 60 + 20) * 1000,
        releaseDate: "2026-10-02",
        description: "Como cada cidade soa de manhã, de tarde e de madrugada.",
    },
];

var me = { id: "marina.ilha", display_name: "Marina", type: "user", uri: "spotify:user:marina.ilha" };

var users = {
    "marina.ilha": me,
    "bia.rocha": { id: "bia.rocha", display_name: "Bia Rocha", type: "user", uri: "spotify:user:bia.rocha" },
    spotify: { id: "spotify", display_name: "Spotify", type: "user", uri: "spotify:user:spotify" },
};

// own: the account owns it (Spotify lists items only then); total: what
// Spotify reports when it is larger than the tracks known here.
var playlists = [
    {
        id: "estrada",
        name: "Estrada à noite",
        owner: "marina.ilha",
        collaborative: false,
        tracks: [
            "neon-coast-1",
            "correnteza-1",
            "signal-park-1",
            "neon-coast-4",
            "quiet-weather-3",
            "paper-satellites-2",
            "neon-coast-7",
            "correnteza-5",
            "signal-park-3",
            "neon-coast-6",
            "paper-satellites-4",
            "correnteza-7",
        ],
    },
    {
        id: "foco",
        name: "Foco profundo",
        owner: "marina.ilha",
        collaborative: false,
        tracks: [
            "quiet-weather-1",
            "quiet-weather-2",
            "neon-coast-3",
            "quiet-weather-5",
            "paper-satellites-3",
            "quiet-weather-4",
        ],
    },
    {
        id: "domingo",
        name: "Cozinha de domingo",
        owner: "bia.rocha",
        collaborative: true,
        tracks: ["girassol-1", "girassol-2", "correnteza-3", "girassol-4", "cerrado-2", "girassol-5"],
    },
    {
        id: "descobertas",
        name: "Descobertas da semana",
        owner: "spotify",
        collaborative: false,
        total: 30,
        tracks: ["cerrado-1", "faisca-1", "paper-satellites-1", "girassol-3"],
    },
    {
        id: "corrida",
        name: "Corrida 170 bpm",
        owner: "marina.ilha",
        collaborative: false,
        tracks: ["signal-park-2", "cerrado-4", "faisca-1", "neon-coast-2", "cerrado-3"],
    },
    { id: "nova", name: "Nova playlist", owner: "marina.ilha", collaborative: false, tracks: [] },
];

// When each liked song was saved (the `added_at` of GET /me/tracks), newest first like `liked`.
var likedAdded = {
    "correnteza-1": "2026-10-20T21:14:05Z",
    "neon-coast-1": "2026-10-08T19:02:41Z",
    "girassol-2": "2026-09-21T08:47:12Z",
    "quiet-weather-1": "2026-08-30T23:10:58Z",
    "paper-satellites-2": "2026-07-14T17:25:33Z",
    "cerrado-4": "2026-05-29T12:03:09Z",
    "neon-coast-4": "2026-04-02T22:41:50Z",
    "girassol-1": "2026-02-11T10:16:27Z",
    "correnteza-3": "2025-12-24T18:55:02Z",
    "signal-park-4": "2025-10-05T14:30:44Z",
    "quiet-weather-3": "2025-08-17T20:08:19Z",
    "neon-coast-2": "2025-06-12T09:37:56Z",
};

// Saved albums (GET /me/albums), newest first: [album id, added_at].
var savedAlbums = [
    ["correnteza", "2026-10-12T20:31:07Z"],
    ["neon-coast", "2026-08-03T18:44:21Z"],
    ["quiet-weather", "2026-05-19T09:12:55Z"],
    ["girassol", "2026-02-27T21:06:40Z"],
];

// Followed artists (GET /me/following) in follow order, as the API lists them (not by name).
var followed = ["mare", "lumen", "pines", "vera", "nadia"];

// Liked songs, newest first (PUT/DELETE /me/library change the live copy in player-state.js).
var liked = [
    "correnteza-1",
    "neon-coast-1",
    "girassol-2",
    "quiet-weather-1",
    "paper-satellites-2",
    "cerrado-4",
    "neon-coast-4",
    "girassol-1",
    "correnteza-3",
    "signal-park-4",
    "quiet-weather-3",
    "neon-coast-2",
];

var likedUri = "spotify:user:marina.ilha:collection";

// Recently played, newest first: [item id, minutes ago or "yesterday", context uri].
// Today's five, then yesterday at 22:14. The episode carries the show's
// context so "Jump back in" reaches the show like the mock's (the real
// endpoint lists tracks only; clients drop the episode row from Recent).
var recent = [
    ["correnteza-1", 4, "spotify:album:correnteza"],
    ["neon-coast-1", 12, "spotify:playlist:estrada"],
    ["quiet-weather-1", 38, "spotify:album:quiet-weather"],
    ["girassol-2", 60, likedUri],
    ["varanda-112", 90, "spotify:show:varanda"],
    ["paper-satellites-2", 120, "spotify:album:paper-satellites"],
    ["cerrado-1", "yesterday", "spotify:playlist:descobertas"],
    ["neon-coast-3", "yesterday", "spotify:playlist:foco"],
    ["signal-park-1", "yesterday", "spotify:album:signal-park"],
];

var topTracks = ["correnteza-1", "neon-coast-1", "girassol-1", "paper-satellites-1", "cerrado-1"];
var topArtists = ["mare", "lumen", "vera", "nadia", "pines"];

// Spotify's own "next from" queue for the starting context, and Isla's
// "Queued by you" list as the mock starts it (the queue area seeds it in mock mode).
var queueNext = ["correnteza-2", "correnteza-3", "correnteza-4", "correnteza-5", "correnteza-6", "correnteza-7"];
var queuedByYou = ["girassol-2", "paper-satellites-3"];

// supports_volume false: a TV that ignores volume; restricted: listed but not controllable.
var devices = [
    { id: "isla", name: "Isla", type: "Computer", volume: 62, supportsVolume: true, restricted: false },
    { id: "phone", name: "Telefone", type: "Smartphone", volume: 40, supportsVolume: true, restricted: false },
    { id: "sala", name: "Sala de estar", type: "Speaker", volume: 25, supportsVolume: true, restricted: false },
    { id: "tv", name: "TV do quarto", type: "TV", volume: 0, supportsVolume: false, restricted: true },
];

// Where most scenes start: the track, its position and its context.
var now = { track: "correnteza-1", progressMs: 65900, context: "spotify:album:correnteza", device: "isla" };
