// What the Workshop page and the Workshop source say: isla-system's error codes, why an item cannot play, and the toast after Get in Steam.
.pragma library

// A search that failed, in words that say what to do: [first page, next page], by code. `more`: it was the next page, which Try again
// (beside the words) asks for again.
const searchErrors = {
    offline: [
        QT_TR_NOOP("Steam cannot be reached. Check the connection, then search again."),
        QT_TR_NOOP("Steam cannot be reached. Check the connection, then try again."),
    ],
    timeout: [
        QT_TR_NOOP("Steam took too long to answer. Wait a moment, then search again."),
        QT_TR_NOOP("Steam took too long to answer. Wait a moment, then try again."),
    ],
    key: [QT_TR_NOOP("Steam refused the API key. Change it with the key button, or remove it.")],
    noKey: [QT_TR_NOOP("Searching the Workshop needs your Steam Web API key.")],
    busy: [
        QT_TR_NOOP("Steam asks to slow down. Wait a minute, then search again."),
        QT_TR_NOOP("Steam asks to slow down. Wait a minute, then try again."),
    ],
    helper: [QT_TR_NOOP("Isla's system helper is not running, so the Workshop cannot be searched.")],
    failed: [
        QT_TR_NOOP("The search failed. Wait a moment, then search again."),
        QT_TR_NOOP("The next page failed to load. Wait a moment, then try again."),
    ],
};

function searchError(code, more) {
    const lines = searchErrors[code] ?? searchErrors.failed;
    return qsTr(lines[more ? 1 : 0] ?? lines[0]);
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return qsTr("That is not a Steam Web API key: it has 32 digits and letters A to F.");
    return noKeyring();
}

// No Secret Service answers (the key form's standing error).
function noKeyring() {
    return qsTr("No keyring is running, so the key can't be saved.");
}

// The key form's line: where to get a key, and where Isla keeps it.
function keyHint() {
    return qsTr(
        "Searching the Workshop needs your own key: register one at steamcommunity.com/dev/apikey (any domain name works). Isla keeps it in the keyring, never in its files."
    );
}

// Why a subscribed item cannot be picked: [title, line], from
// isla-system's reason code.
const reasons = {
    scene: [QT_TR_NOOP("Scene"), QT_TR_NOOP("Isla plays Workshop videos only")],
    web: [QT_TR_NOOP("Web wallpaper"), QT_TR_NOOP("Isla never runs web pages")],
    application: [QT_TR_NOOP("Application"), QT_TR_NOOP("Isla never runs programs")],
    type: [QT_TR_NOOP("Unknown kind"), QT_TR_NOOP("Isla plays Workshop videos only")],
    noProject: [QT_TR_NOOP("Can't be read"), QT_TR_NOOP("It has no project.json")],
    projectTooLarge: [QT_TR_NOOP("Can't be read"), QT_TR_NOOP("Its project.json is over 64 KB")],
    badJson: [QT_TR_NOOP("Can't be read"), QT_TR_NOOP("Its project.json is damaged")],
    badFile: [QT_TR_NOOP("Can't be read"), QT_TR_NOOP("Its video's name is not allowed")],
    link: [QT_TR_NOOP("Outside its folder"), QT_TR_NOOP("It links out of the item")],
    missingFile: [QT_TR_NOOP("Video missing"), QT_TR_NOOP("Steam may still be downloading it")],
    notVideo: [QT_TR_NOOP("Not a video"), QT_TR_NOOP("Isla plays mp4, webm and mkv")],
    tooLarge: [QT_TR_NOOP("Too large to play"), QT_TR_NOOP("Over 1 GB")],
};

function reason(code) {
    const found = reasons[code] ?? [QT_TR_NOOP("Can't be played"), QT_TR_NOOP("Isla cannot read this item")];
    return found.map((line) => qsTr(line));
}

// The glyph name (Theme.glyph) a reason shows.
function glyph(code) {
    return code === "scene"
        ? "cube" // i18n: not text
        : code === "web"
          ? "web" // i18n: not text
          : code === "application"
            ? "program" // i18n: not text
            : code === "link"
              ? "link" // i18n: not text
              : "fileAlert";
}
