// What the Wallpaper page says about a moving wallpaper: why it is paused and when it plays again, the rate and the part it plays on, and why a video cannot play.
.pragma library
.import "../i18n/fill.js" as Fill

const titles = {
    game: QT_TRID_NOOP("wallpaper.words.pausedAGameIsRunning"),
    locked: QT_TRID_NOOP("wallpaper.words.pausedTheScreenIsLocked"),
    "monitor-off": QT_TRID_NOOP("wallpaper.words.pausedTheMonitorIsOff"),
    "power-saver": QT_TRID_NOOP("wallpaper.words.pausedPowerSaverIsOn"),
    "reduced-motion": QT_TRID_NOOP("wallpaper.words.pausedReducedMotionIsOn"),
    paused: QT_TRID_NOOP("wallpaper.words.paused"),
    fullscreen: QT_TRID_NOOP("wallpaper.words.pausedAFullscreenWindow"),
    maximized: QT_TRID_NOOP("wallpaper.words.pausedAMaximizedWindow"),
    windows: QT_TRID_NOOP("wallpaper.words.pausedWindowsCoverTheScreen"),
};

const subs = {
    game: QT_TRID_NOOP("wallpaper.words.playsAgainWhenItCloses"),
    locked: QT_TRID_NOOP("wallpaper.words.playsAgainAfterUnlocking"),
    "monitor-off": QT_TRID_NOOP("wallpaper.words.playsAgainWhenTheMonitor"),
    "power-saver": QT_TRID_NOOP("wallpaper.words.playsAgainInBalancedOr"),
    "reduced-motion": QT_TRID_NOOP("wallpaper.words.islandSettingsReducedMotion"),
    paused: QT_TRID_NOOP("wallpaper.words.playToStartItAgain"),
    fullscreen: QT_TRID_NOOP("wallpaper.words.playsAgainWhenItLeaves"),
    maximized: QT_TRID_NOOP("wallpaper.words.playsAgainWhenItIs"),
    windows: QT_TRID_NOOP("wallpaper.words.playsAgainWhenTheDesktop"),
};

const parts = {
    gpu: QT_TRID_NOOP("wallpaper.words.theGraphicsCard"),
    cpu: QT_TRID_NOOP("wallpaper.words.theProcessor"),
};

// `reason` is WallpaperActivity's ("" plays).
function title(reason) {
    return reason === "" ? qsTrId("wallpaper.words.playing") : qsTrId(titles[reason] ?? titles.paused);
}

// `rates` is [[output, fps]] of the outputs it plays on; `part` what
// decodes a video ("gpu", "cpu"; "" for a shader); `unlimited` when its
// player runs without the systemd scope's caps.
function sub(reason, rates, part, unlimited) {
    if (reason !== "") return subs[reason] ? qsTrId(subs[reason]) : "";
    if (unlimited) return qsTrId("wallpaper.words.runningWithoutResourceLimits");
    const line = rates.map((r) => Fill.fill(qsTrId("wallpaper.words.fpsOn"), [Math.round(r[1]), r[0]])).join(", ");
    return parts[part] ? Fill.fill(qsTrId("wallpaper.words.on"), [line, qsTrId(parts[part])]) : line;
}

// The Decoder row's line: what Automatic picked for the video shown
// (`used`, "" before it plays), or what the choice costs.
function decoder(choice, used) {
    if (choice === "gpu") return qsTrId("wallpaper.words.lessWorkForTheProcessor");
    if (choice === "cpu") return qsTrId("wallpaper.words.keepsTheGraphicsCardIdle");
    if (used === "gpu") return qsTrId("wallpaper.words.graphicsCardForThisVideo");
    if (used === "cpu") return qsTrId("wallpaper.words.processorForThisVideo");
    return qsTrId("wallpaper.words.picksPerVideoFromIts");
}

const failures = {
    missing: [QT_TRID_NOOP("wallpaper.words.notFound"), QT_TRID_NOOP("wallpaper.words.theFileIsGone")],
    "not-video": [QT_TRID_NOOP("wallpaper.words.notAVideo"), QT_TRID_NOOP("wallpaper.words.noVideoTrackIslaCan")],
    unsupported: [QT_TRID_NOOP("wallpaper.words.codecNotSupported"), QT_TRID_NOOP("wallpaper.words.islaPlaysH264Hevc")],
    "decode-failed": [QT_TRID_NOOP("wallpaper.words.cantBePlayed"), QT_TRID_NOOP("wallpaper.words.theFileIsDamagedOr")],
    "gpu-unavailable": [
        QT_TRID_NOOP("wallpaper.words.cantBeShown"),
        QT_TRID_NOOP("wallpaper.words.theGraphicsCardDidNot"),
    ],
    crashed: [
        QT_TRID_NOOP("wallpaper.words.cantBePlayed"),
        QT_TRID_NOOP("wallpaper.words.thePlayerStoppedWhileReading"),
    ],
    unavailable: [
        QT_TRID_NOOP("wallpaper.words.videosAreOff"),
        QT_TRID_NOOP("wallpaper.words.islaWallpaperPlayerIsNot"),
    ],
    "old-kernel": [
        QT_TRID_NOOP("wallpaper.words.videoNeedsLandlock"),
        QT_TRID_NOOP("wallpaper.words.theSystemsLandlockIsOff"),
    ],
};

const limits = {
    size: QT_TRID_NOOP("wallpaper.words.over1Gb"),
    resolution: QT_TRID_NOOP("wallpaper.words.over7680x4320"),
    rate: QT_TRID_NOOP("wallpaper.words.over240Fps"),
    duration: QT_TRID_NOOP("wallpaper.words.over6Hours"),
};

// [title, line] for a video that cannot play (VideoCheck's or
// VideoWallpaper's `error` and `limit`).
function failure(error, limit) {
    if (error === "too-large")
        return [
            qsTrId("wallpaper.words.tooLargeToPlay"),
            qsTrId(limits[limit] ?? QT_TRID_NOOP("wallpaper.words.over8k240FpsOr")),
        ];
    const found = failures[error] ?? [
        QT_TRID_NOOP("wallpaper.words.cantBePlayed"),
        QT_TRID_NOOP("wallpaper.words.thePlayerCouldNotRead"),
    ];
    return found.map((line) => qsTrId(line));
}
