// Shortcut sheet table and the helpers that flatten it into one model per column.
.pragma library

// Keys: a string is one key cap, an array of strings is one combo (caps side
// by side), an array of arrays is alternatives joined by a slash. Names in
// GLYPHS become Nerd Font glyph caps.
var SHEET = [
    [
        [
            QT_TR_NOOP("Playback"),
            [
                [QT_TR_NOOP("Play or pause"), "Space"], // i18n: not text
                [QT_TR_NOOP("Play or pause, even in search"), ["Ctrl", "Space"]], // i18n: not text
                [QT_TR_NOOP("Previous, next song"), ["Ctrl", "Left", "Right"]], // i18n: not text
                [QT_TR_NOOP("Seek 10 s"), ["Left", "Right"]], // i18n: not text
                [QT_TR_NOOP("Volume down, up"), ["Ctrl", "Down", "Up"]], // i18n: not text
                [QT_TR_NOOP("Mute"), ["Ctrl", "M"]], // i18n: not text
                [QT_TR_NOOP("Shuffle"), ["Ctrl", "S"]], // i18n: not text
                [QT_TR_NOOP("Repeat"), ["Ctrl", "R"]], // i18n: not text
                [QT_TR_NOOP("Like"), ["Ctrl", "L"]], // i18n: not text
            ],
        ],
        [
            QT_TR_NOOP("Lyrics"),
            [
                [QT_TR_NOOP("Open or close the lyrics"), ["Ctrl", "Y"]], // i18n: not text
                [QT_TR_NOOP("Follow the song again"), "F"],
                [
                    QT_TR_NOOP("Timing earlier, later"),
                    [
                        ["Alt", "["], // i18n: not text
                        ["Alt", "]"], // i18n: not text
                    ],
                ],
                [QT_TR_NOOP("Pick a line, play from it"), ["Up", "Down", "Enter"]], // i18n: not text
            ],
        ],
    ],
    [
        [
            QT_TR_NOOP("Navigate"),
            [
                [QT_TR_NOOP("Search (or just type)"), "/"],
                [QT_TR_NOOP("Library lists"), "Tab"], // i18n: not text
                [QT_TR_NOOP("Move in a list"), ["Up", "Down"]], // i18n: not text
                [QT_TR_NOOP("First, last in a list"), [["Home"], ["End"]]], // i18n: not text
                [QT_TR_NOOP("Sort the list"), ["Ctrl", "O"]], // i18n: not text
                [QT_TR_NOOP("Play the selection"), "Enter"], // i18n: not text
                [QT_TR_NOOP("Add to queue"), ["Shift", "Enter"]], // i18n: not text
                [QT_TR_NOOP("Open, go back"), ["Right", "Left"]], // i18n: not text
                [QT_TR_NOOP("Devices"), ["Ctrl", "D"]], // i18n: not text
                [QT_TR_NOOP("Move focus between controls"), ["Ctrl", "Tab"]], // i18n: not text
                [QT_TR_NOOP("Step back, then close"), "Esc"], // i18n: not text
            ],
        ],
        [
            QT_TR_NOOP("Island"),
            [
                [QT_TR_NOOP("Open or close Spotify"), ["Super", "S"]], // i18n: not text
                [QT_TR_NOOP("Hold for key hints"), "Alt"], // i18n: not text
                [QT_TR_NOOP("Media keys play, skip"), [["PlayPause"], ["SkipPrevious"], ["SkipNext"]]], // i18n: not text
                [QT_TR_NOOP("This sheet"), "?"],
            ],
        ],
    ],
];

// Material Design code points (md.js in the mock) and how a reader says them.
var GLYPHS = {
    Left: [0xf004d, QT_TR_NOOP("Left arrow")],
    Right: [0xf0054, QT_TR_NOOP("Right arrow")],
    Up: [0xf005d, QT_TR_NOOP("Up arrow")],
    Down: [0xf0045, QT_TR_NOOP("Down arrow")],
    Enter: [0xf0311, QT_TR_NOOP("Enter")],
    PlayPause: [0xf040e, QT_TR_NOOP("Play pause key")],
    SkipPrevious: [0xf04ae, QT_TR_NOOP("Previous track key")],
    SkipNext: [0xf04ad, QT_TR_NOOP("Next track key")],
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
    return GLYPHS[name] ? qsTr(GLYPHS[name][1]) : name;
}

// Normalizes a key spec into a list of combos, each a list of key names.
function combosOf(spec) {
    return Array.isArray(spec) && Array.isArray(spec[0]) ? spec : [[].concat(spec)];
}

function row(entry) {
    var combos = combosOf(entry[1]);
    return {
        label: qsTr(entry[0]),
        combos: combos.map((c) => c.map(cap)),
        spoken: qsTr(entry[0]) + ": " + combos.map((c) => c.map(spokenCap).join(" ")).join(qsTr(" or ")),
    };
}

// One entry per column: a list of { title, rows: [{ label, combos, spoken }] },
// every cap resolved to { text, glyph }.
function columns() {
    return SHEET.map((groups) => groups.map((g) => ({ title: qsTr(g[0]), rows: g[1].map(row) })));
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
