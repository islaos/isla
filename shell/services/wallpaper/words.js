// What the Wallpaper page says about a moving wallpaper: why it is paused and when it plays again, the rate and the part it plays on, and why a video cannot play.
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

const parts = {
    "gpu": "the graphics card",
    "cpu": "the processor"
};

// `reason` is WallpaperActivity's ("" plays).
function title(reason) {
    return reason === "" ? "Playing" : (titles[reason] ?? "Paused");
}

// `rates` is [[output, fps]] of the outputs it plays on; `part` what
// decodes a video ("gpu", "cpu"; "" for a shader); `unlimited` when its
// player runs without the systemd scope's caps.
function sub(reason, rates, part, unlimited) {
    if (reason !== "")
        return subs[reason] ?? "";
    if (unlimited)
        return "Running without resource limits";
    const line = rates.map(r => Math.round(r[1]) + " fps on " + r[0]).join(", ");
    return parts[part] ? line + ", on " + parts[part] : line;
}

// The Decoder row's line: what Automatic picked for the video shown
// (`used`, "" before it plays), or what the choice costs.
function decoder(choice, used) {
    if (choice === "gpu")
        return "Less work for the processor, more power";
    if (choice === "cpu")
        return "Keeps the graphics card idle, more work for the processor";
    if (used === "gpu")
        return "Graphics card for this video";
    if (used === "cpu")
        return "Processor for this video";
    return "Picks per video, from its size and rate";
}

const failures = {
    "missing": ["Not found", "The file is gone"],
    "not-video": ["Not a video", "No video track Isla can read"],
    "unsupported": ["Codec not supported", "Isla plays H.264, HEVC, VP8, VP9 and AV1"],
    "decode-failed": ["Can't be played", "The file is damaged or incomplete"],
    "gpu-unavailable": ["Can't be shown", "The graphics card did not take its frames"],
    "crashed": ["Can't be played", "The player stopped while reading it"],
    "unavailable": ["Videos are off", "isla-wallpaper-player is not installed"],
    "old-kernel": ["Video needs Landlock", "The system's Landlock is off or older than Linux 6.2"]
};

const limits = {
    "size": "Over 1 GB",
    "resolution": "Over 7680x4320",
    "rate": "Over 240 fps",
    "duration": "Over 6 hours"
};

// [title, line] for a video that cannot play (VideoCheck's or
// VideoWallpaper's `error` and `limit`).
function failure(error, limit) {
    if (error === "too-large")
        return ["Too large to play", limits[limit] ?? "Over 8K, 240 fps or 6 hours"];
    return failures[error] ?? ["Can't be played", "The player could not read it"];
}
