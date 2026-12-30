// What the Wallpaper page says about a moving wallpaper: why it is paused and when it plays again, the rate and the part it plays on, and why a video cannot play.
.pragma library
.import "../i18n/fill.js" as Fill

const titles = {
    game: QT_TR_NOOP("Paused: a game is running"),
    locked: QT_TR_NOOP("Paused: the screen is locked"),
    "monitor-off": QT_TR_NOOP("Paused: the monitor is off"),
    "power-saver": QT_TR_NOOP("Paused: Power saver is on"),
    "reduced-motion": QT_TR_NOOP("Paused: Reduced motion is on"),
    paused: QT_TR_NOOP("Paused"),
    fullscreen: QT_TR_NOOP("Paused: a fullscreen window"),
    maximized: QT_TR_NOOP("Paused: a maximized window"),
    windows: QT_TR_NOOP("Paused: windows cover the screen"),
};

const subs = {
    game: QT_TR_NOOP("Plays again when it closes"),
    locked: QT_TR_NOOP("Plays again after unlocking"),
    "monitor-off": QT_TR_NOOP("Plays again when the monitor wakes"),
    "power-saver": QT_TR_NOOP("Plays again in Balanced or Performance"),
    "reduced-motion": QT_TR_NOOP("Island settings, Reduced motion"),
    paused: QT_TR_NOOP("Play to start it again"),
    fullscreen: QT_TR_NOOP("Plays again when it leaves fullscreen"),
    maximized: QT_TR_NOOP("Plays again when it is restored"),
    windows: QT_TR_NOOP("Plays again when the desktop shows"),
};

const parts = {
    gpu: QT_TR_NOOP("the graphics card"),
    cpu: QT_TR_NOOP("the processor"),
};

// `reason` is WallpaperActivity's ("" plays).
function title(reason) {
    return reason === "" ? qsTr("Playing") : qsTr(titles[reason] ?? titles.paused);
}

// `rates` is [[output, fps]] of the outputs it plays on; `part` what
// decodes a video ("gpu", "cpu"; "" for a shader); `unlimited` when its
// player runs without the systemd scope's caps.
function sub(reason, rates, part, unlimited) {
    if (reason !== "") return subs[reason] ? qsTr(subs[reason]) : "";
    if (unlimited) return qsTr("Running without resource limits");
    const line = rates.map((r) => Fill.fill(qsTr("%1 fps on %2"), [Math.round(r[1]), r[0]])).join(", ");
    return parts[part] ? Fill.fill(qsTr("%1, on %2"), [line, qsTr(parts[part])]) : line;
}

// The Decoder row's line: what Automatic picked for the video shown
// (`used`, "" before it plays), or what the choice costs.
function decoder(choice, used) {
    if (choice === "gpu") return qsTr("Less work for the processor, more power");
    if (choice === "cpu") return qsTr("Keeps the graphics card idle, more work for the processor");
    if (used === "gpu") return qsTr("Graphics card for this video");
    if (used === "cpu") return qsTr("Processor for this video");
    return qsTr("Picks per video, from its size and rate");
}

const failures = {
    missing: [QT_TR_NOOP("Not found"), QT_TR_NOOP("The file is gone")],
    "not-video": [QT_TR_NOOP("Not a video"), QT_TR_NOOP("No video track Isla can read")],
    unsupported: [QT_TR_NOOP("Codec not supported"), QT_TR_NOOP("Isla plays H.264, HEVC, VP8, VP9 and AV1")],
    "decode-failed": [QT_TR_NOOP("Can't be played"), QT_TR_NOOP("The file is damaged or incomplete")],
    "gpu-unavailable": [QT_TR_NOOP("Can't be shown"), QT_TR_NOOP("The graphics card did not take its frames")],
    crashed: [QT_TR_NOOP("Can't be played"), QT_TR_NOOP("The player stopped while reading it")],
    unavailable: [QT_TR_NOOP("Videos are off"), QT_TR_NOOP("isla-wallpaper-player is not installed")],
    "old-kernel": [
        QT_TR_NOOP("Video needs Landlock"),
        QT_TR_NOOP("The system's Landlock is off or older than Linux 6.2"),
    ],
};

const limits = {
    size: QT_TR_NOOP("Over 1 GB"),
    resolution: QT_TR_NOOP("Over 7680x4320"),
    rate: QT_TR_NOOP("Over 240 fps"),
    duration: QT_TR_NOOP("Over 6 hours"),
};

// [title, line] for a video that cannot play (VideoCheck's or
// VideoWallpaper's `error` and `limit`).
function failure(error, limit) {
    if (error === "too-large")
        return [qsTr("Too large to play"), qsTr(limits[limit] ?? QT_TR_NOOP("Over 8K, 240 fps or 6 hours"))];
    const found = failures[error] ?? [QT_TR_NOOP("Can't be played"), QT_TR_NOOP("The player could not read it")];
    return found.map((line) => qsTr(line));
}
