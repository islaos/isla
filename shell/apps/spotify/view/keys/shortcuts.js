// Shortcut sheet table and the helpers that flatten it into one model per column.
.pragma library

// Keys: a string is one key cap, an array of strings is one combo (caps side
// by side), an array of arrays is alternatives joined by a slash. Names in
// GLYPHS become Nerd Font glyph caps.
var SHEET = [
    [
        [
            QT_TRID_NOOP("spotify.shortcuts.playback"),
            [
                [QT_TRID_NOOP("spotify.shortcuts.playOrPause"), "Space"], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.playOrPauseEvenIn"), ["Ctrl", "Space"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.previousNextSong"), ["Ctrl", "Left", "Right"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.seek10S"), ["Left", "Right"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.volumeDownUp"), ["Ctrl", "Down", "Up"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.mute"), ["Ctrl", "M"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.shuffle"), ["Ctrl", "S"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.repeat"), ["Ctrl", "R"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.like"), ["Ctrl", "L"]], // i18n: not text
            ],
        ],
        [
            QT_TRID_NOOP("spotify.shortcuts.lyrics"),
            [
                [QT_TRID_NOOP("spotify.shortcuts.openOrCloseTheLyrics"), ["Ctrl", "Y"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.followTheSongAgain"), "F"],
                [
                    QT_TRID_NOOP("spotify.shortcuts.timingEarlierLater"),
                    [
                        ["Alt", "["], // i18n: not text
                        ["Alt", "]"], // i18n: not text
                    ],
                ],
                [QT_TRID_NOOP("spotify.shortcuts.pickALinePlayFrom"), ["Up", "Down", "Enter"]], // i18n: not text
            ],
        ],
    ],
    [
        [
            QT_TRID_NOOP("spotify.shortcuts.navigate"),
            [
                [QT_TRID_NOOP("spotify.shortcuts.searchOrJustType"), "/"],
                [QT_TRID_NOOP("spotify.shortcuts.libraryLists"), "Tab"], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.moveInAList"), ["Up", "Down"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.firstLastInAList"), [["Home"], ["End"]]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.sortTheList"), ["Ctrl", "O"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.playTheSelection"), "Enter"], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.addToQueue"), ["Shift", "Enter"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.openGoBack"), ["Right", "Left"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.devices"), ["Ctrl", "D"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.moveFocusBetweenControls"), ["Ctrl", "Tab"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.stepBackThenClose"), "Esc"], // i18n: not text
            ],
        ],
        [
            QT_TRID_NOOP("spotify.shortcuts.island"),
            [
                [QT_TRID_NOOP("spotify.shortcuts.openOrCloseSpotify"), ["Super", "S"]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.holdForKeyHints"), "Alt"], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.mediaKeysPlaySkip"), [["PlayPause"], ["SkipPrevious"], ["SkipNext"]]], // i18n: not text
                [QT_TRID_NOOP("spotify.shortcuts.thisSheet"), "?"],
            ],
        ],
    ],
];

// Material Design code points (md.js in the mock) and how a reader says them.
var GLYPHS = {
    Left: [0xf004d, QT_TRID_NOOP("spotify.shortcuts.leftArrow")],
    Right: [0xf0054, QT_TRID_NOOP("spotify.shortcuts.rightArrow")],
    Up: [0xf005d, QT_TRID_NOOP("spotify.shortcuts.upArrow")],
    Down: [0xf0045, QT_TRID_NOOP("spotify.shortcuts.downArrow")],
    Enter: [0xf0311, QT_TRID_NOOP("spotify.shortcuts.enter")],
    PlayPause: [0xf040e, QT_TRID_NOOP("spotify.shortcuts.playPauseKey")],
    SkipPrevious: [0xf04ae, QT_TRID_NOOP("spotify.shortcuts.previousTrackKey")],
    SkipNext: [0xf04ad, QT_TRID_NOOP("spotify.shortcuts.nextTrackKey")],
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
    return GLYPHS[name] ? qsTrId(GLYPHS[name][1]) : name;
}

// Normalizes a key spec into a list of combos, each a list of key names.
function combosOf(spec) {
    return Array.isArray(spec) && Array.isArray(spec[0]) ? spec : [[].concat(spec)];
}

function row(entry) {
    var combos = combosOf(entry[1]);
    var label = qsTrId(entry[0]);
    var spoken = combos.map((c) => c.map(spokenCap).join(" ")).join(qsTrId("spotify.shortcuts.or"));
    return { label: label, combos: combos.map((c) => c.map(cap)), spoken: label + ": " + spoken };
}

// One entry per column: a list of { title, rows: [{ label, combos, spoken }] },
// every cap resolved to { text, glyph }.
function columns() {
    return SHEET.map((groups) => groups.map((g) => ({ title: qsTrId(g[0]), rows: g[1].map(row) })));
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
