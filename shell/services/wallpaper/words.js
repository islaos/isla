// What the Wallpaper page says about a moving wallpaper: why it is paused and when it plays again, or the rate it plays at.
.pragma library

const titles = {
    "game": "Paused: a game is running",
    "locked": "Paused: the screen is locked",
    "monitor-off": "Paused: the monitor is off",
    "power-saver": "Paused: Power saver is on",
    "reduced-motion": "Paused: Reduced motion is on",
    "paused": "Paused",
    "fullscreen": "Paused: a fullscreen window",
    "maximized": "Paused: a maximized window",
    "windows": "Paused: windows cover the screen"
};

const subs = {
    "game": "Plays again when it closes",
    "locked": "Plays again after unlocking",
    "monitor-off": "Plays again when the monitor wakes",
    "power-saver": "Plays again in Balanced or Performance",
    "reduced-motion": "Island settings, Reduced motion",
    "paused": "Play to start it again",
    "fullscreen": "Plays again when it leaves fullscreen",
    "maximized": "Plays again when it is restored",
    "windows": "Plays again when the desktop shows"
};

// `reason` is WallpaperActivity's ("" plays).
function title(reason) {
    return reason === "" ? "Playing" : (titles[reason] ?? "Paused");
}

// `rates` is [[output, fps]] of the outputs it plays on.
function sub(reason, rates) {
    if (reason !== "")
        return subs[reason] ?? "";
    return rates.map(r => Math.round(r[1]) + " fps on " + r[0]).join(", ");
}
