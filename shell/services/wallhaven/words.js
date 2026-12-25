// What the Wallhaven page says for isla-system's error codes, and the line a finished download or wallpaper change shows.
.pragma library

// A search that failed, in words that say what to do. `more`: it was the
// next page, which Try again (beside the words) asks for again.
function searchError(code, more) {
    const again = more ? "try again" : "search again";
    switch (code) {
        case "offline":
            return "Wallhaven cannot be reached. Check the connection, then " + again + ".";
        case "timeout":
            return "Wallhaven took too long to answer. Wait a moment, then " + again + ".";
        case "key":
            return "Wallhaven refused the API key. Change it with the key button, or remove it.";
        case "busy":
            return "Wallhaven asks to slow down. Wait a minute, then " + again + ".";
        case "helper":
            return "Isla's system helper is not running, so Wallhaven cannot be searched.";
        default:
            return (
                (more ? "The next page failed to load" : "The search failed") + ". Wait a moment, then " + again + "."
            );
    }
}

// A download that failed (the toast).
function downloadError(code) {
    switch (code) {
        case "timeout":
            return "The download stalled. Try again.";
        case "tooLarge":
            return "The image is over 50 MB, so it was not saved.";
        case "notImage":
            return "Wallhaven sent something that is not an image, so it was not saved.";
        case "offline":
            return "Wallhaven cannot be reached. Check the connection.";
        case "busy":
            return "That wallpaper is already downloading.";
        case "unknownId":
            return "That result is gone. Search again.";
        default:
            return "The download failed. Try again.";
    }
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return "That is not a Wallhaven API key: it has letters and digits only.";
    return noKeyring;
}

// No Secret Service answers (the key form's standing error).
var noKeyring = "No keyring is running, so the key can't be saved.";

// "on both monitors", "on DP-2", "on all monitors".
function where(target, outputs) {
    if (target !== "") return "on " + target;
    return outputs === 2 ? "on both monitors" : outputs === 1 ? "" : "on all monitors";
}
