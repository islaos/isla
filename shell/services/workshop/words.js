// What the Workshop page and the Workshop source say: isla-system's error codes, why an item cannot play, and the toast after Get in Steam.
.pragma library

// A search that failed, in words that say what to do. `more`: it was the
// next page, which Try again (beside the words) asks for again.
function searchError(code, more) {
    const again = more ? "try again" : "search again";
    switch (code) {
        case "offline":
            return "Steam cannot be reached. Check the connection, then " + again + ".";
        case "timeout":
            return "Steam took too long to answer. Wait a moment, then " + again + ".";
        case "key":
            return "Steam refused the API key. Change it with the key button, or remove it.";
        case "noKey":
            return "Searching the Workshop needs your Steam Web API key.";
        case "busy":
            return "Steam asks to slow down. Wait a minute, then " + again + ".";
        case "helper":
            return "Isla's system helper is not running, so the Workshop cannot be searched.";
        default:
            return (
                (more ? "The next page failed to load" : "The search failed") + ". Wait a moment, then " + again + "."
            );
    }
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return "That is not a Steam Web API key: it has 32 digits and letters A to F.";
    return noKeyring;
}

// No Secret Service answers (the key form's standing error).
var noKeyring = "No keyring is running, so the key can't be saved.";

// The key form's line: where to get a key, and where Isla keeps it.
var keyHint =
    "Searching the Workshop needs your own key: register one at steamcommunity.com/dev/apikey (any domain name works). Isla keeps it in the keyring, never in its files.";

// Why a subscribed item cannot be picked: [title, line], from
// isla-system's reason code.
const reasons = {
    scene: ["Scene", "Isla plays Workshop videos only"],
    web: ["Web wallpaper", "Isla never runs web pages"],
    application: ["Application", "Isla never runs programs"],
    type: ["Unknown kind", "Isla plays Workshop videos only"],
    noProject: ["Can't be read", "It has no project.json"],
    projectTooLarge: ["Can't be read", "Its project.json is over 64 KB"],
    badJson: ["Can't be read", "Its project.json is damaged"],
    badFile: ["Can't be read", "Its video's name is not allowed"],
    link: ["Outside its folder", "It links out of the item"],
    missingFile: ["Video missing", "Steam may still be downloading it"],
    notVideo: ["Not a video", "Isla plays mp4, webm and mkv"],
    tooLarge: ["Too large to play", "Over 1 GB"],
};

function reason(code) {
    return reasons[code] ?? ["Can't be played", "Isla cannot read this item"];
}

// The glyph name (Theme.glyph) a reason shows.
function glyph(code) {
    return code === "scene"
        ? "cube"
        : code === "web"
          ? "web"
          : code === "application"
            ? "program"
            : code === "link"
              ? "link"
              : "fileAlert";
}
