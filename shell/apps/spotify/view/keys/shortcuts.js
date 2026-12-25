// Shortcut sheet table and the helpers that flatten it into one model per column.
.pragma library

// Keys: a string is one key cap, an array of strings is one combo (caps side
// by side), an array of arrays is alternatives joined by a slash. Names in
// GLYPHS become Nerd Font glyph caps.
var SHEET = [
    [
        [
            "Playback",
            [
                ["Play or pause", "Space"],
                ["Play or pause, even in search", ["Ctrl", "Space"]],
                ["Previous, next song", ["Ctrl", "Left", "Right"]],
                ["Seek 10 s", ["Left", "Right"]],
                ["Volume down, up", ["Ctrl", "Down", "Up"]],
                ["Mute", ["Ctrl", "M"]],
                ["Shuffle", ["Ctrl", "S"]],
                ["Repeat", ["Ctrl", "R"]],
                ["Like", ["Ctrl", "L"]],
            ],
        ],
        [
            "Lyrics",
            [
                ["Open or close the lyrics", ["Ctrl", "Y"]],
                ["Follow the song again", "F"],
                [
                    "Timing earlier, later",
                    [
                        ["Alt", "["],
                        ["Alt", "]"],
                    ],
                ],
                ["Pick a line, play from it", ["Up", "Down", "Enter"]],
            ],
        ],
    ],
    [
        [
            "Navigate",
            [
                ["Search (or just type)", "/"],
                ["Library lists", "Tab"],
                ["Move in a list", ["Up", "Down"]],
                ["First, last in a list", [["Home"], ["End"]]],
                ["Sort the list", ["Ctrl", "O"]],
                ["Play the selection", "Enter"],
                ["Add to queue", ["Shift", "Enter"]],
                ["Open, go back", ["Right", "Left"]],
                ["Devices", ["Ctrl", "D"]],
                ["Move focus between controls", ["Ctrl", "Tab"]],
                ["Step back, then close", "Esc"],
            ],
        ],
        [
            "Island",
            [
                ["Open or close Spotify", ["Super", "S"]],
                ["Hold for key hints", "Alt"],
                ["Media keys play, skip", [["PlayPause"], ["SkipPrevious"], ["SkipNext"]]],
                ["This sheet", "?"],
            ],
        ],
    ],
];

// Material Design code points (md.js in the mock) and how a reader says them.
var GLYPHS = {
    Left: [0xf004d, "Left arrow"],
    Right: [0xf0054, "Right arrow"],
    Up: [0xf005d, "Up arrow"],
    Down: [0xf0045, "Down arrow"],
    Enter: [0xf0311, "Enter"],
    PlayPause: [0xf040e, "Play pause key"],
    SkipPrevious: [0xf04ae, "Previous track key"],
    SkipNext: [0xf04ad, "Next track key"],
};

var keyboardGlyph = String.fromCodePoint(0xf097b);
var closeGlyph = String.fromCodePoint(0xf0156);

// Pixel sizes of the sheet's parts, as in the mock's KS table.
var HEAD = 60;
var GROUP = 28;
var GROUP_GAP = 8;
var ROW = 24;
var FOOT = 46;

function cap(name) {
    var glyph = GLYPHS[name];
    return glyph ? { text: String.fromCodePoint(glyph[0]), glyph: true } : { text: name, glyph: false };
}

function spokenCap(name) {
    return GLYPHS[name] ? GLYPHS[name][1] : name;
}

// Normalizes a key spec into a list of combos, each a list of key names.
function combosOf(spec) {
    return Array.isArray(spec) && Array.isArray(spec[0]) ? spec : [[].concat(spec)];
}

function row(entry) {
    var combos = combosOf(entry[1]);
    return {
        label: entry[0],
        combos: combos.map((c) => c.map(cap)),
        spoken: entry[0] + ": " + combos.map((c) => c.map(spokenCap).join(" ")).join(" or "),
    };
}

// One entry per column: a list of { title, rows: [{ label, combos, spoken }] },
// every cap resolved to { text, glyph }.
function columns() {
    return SHEET.map((groups) => groups.map((g) => ({ title: g[0], rows: g[1].map(row) })));
}

function groupHeight(rowCount) {
    return GROUP + rowCount * ROW;
}

// The tallest column: its groups, rows and the gaps between groups.
function bodyHeight() {
    return Math.max.apply(
        null,
        SHEET.map(
            (groups) => groups.reduce((n, g) => n + groupHeight(g[1].length), 0) + GROUP_GAP * (groups.length - 1)
        )
    );
}

function sheetHeight() {
    return HEAD + bodyHeight() + FOOT;
}
