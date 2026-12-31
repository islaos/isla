// What the Workshop page and the Workshop source say: isla-system's error codes, why an item cannot play, and the toast after Get in Steam.
.pragma library

// A search that failed, in words that say what to do: [first page, next page], by code. `more`: it was the next page, which Try again
// (beside the words) asks for again.
const searchErrors = {
    offline: [
        QT_TRID_NOOP("workshop.words.steamCannotBeReachedCheck"),
        QT_TRID_NOOP("workshop.words.steamCannotBeReachedCheckThe"),
    ],
    timeout: [
        QT_TRID_NOOP("workshop.words.steamTookTooLongTo"),
        QT_TRID_NOOP("workshop.words.steamTookTooLongToAnswer"),
    ],
    key: [QT_TRID_NOOP("workshop.words.steamRefusedTheApiKey")],
    noKey: [QT_TRID_NOOP("workshop.words.searchingTheWorkshopNeedsYour")],
    busy: [QT_TRID_NOOP("workshop.words.steamAsksToSlowDown"), QT_TRID_NOOP("workshop.words.steamAsksToSlowDownWait")],
    helper: [QT_TRID_NOOP("workshop.words.islasSystemHelperIsNot")],
    failed: [QT_TRID_NOOP("workshop.words.theSearchFailedWaitA"), QT_TRID_NOOP("workshop.words.theNextPageFailedTo")],
};

function searchError(code, more) {
    const lines = searchErrors[code] ?? searchErrors.failed;
    return qsTrId(lines[more ? 1 : 0] ?? lines[0]);
}

// The API key could not be kept or removed.
function keyError(code) {
    if (code === "invalid") return qsTrId("workshop.words.thatIsNotASteam");
    return noKeyring();
}

// No Secret Service answers (the key form's standing error).
function noKeyring() {
    return qsTrId("workshop.words.noKeyringIsRunningSo");
}

// The key form's line: where to get a key, and where Isla keeps it.
function keyHint() {
    return qsTrId("workshop.words.searchingTheWorkshopNeedsYourOwn");
}

// Why a subscribed item cannot be picked: [title, line], from
// isla-system's reason code.
const reasons = {
    scene: [QT_TRID_NOOP("workshop.words.scene"), QT_TRID_NOOP("workshop.words.islaPlaysWorkshopVideosOnly")],
    web: [QT_TRID_NOOP("workshop.words.webWallpaper"), QT_TRID_NOOP("workshop.words.islaNeverRunsWebPages")],
    application: [QT_TRID_NOOP("workshop.words.application"), QT_TRID_NOOP("workshop.words.islaNeverRunsPrograms")],
    type: [QT_TRID_NOOP("workshop.words.unknownKind"), QT_TRID_NOOP("workshop.words.islaPlaysWorkshopVideosOnly")],
    noProject: [QT_TRID_NOOP("workshop.words.cantBeRead"), QT_TRID_NOOP("workshop.words.itHasNoProjectJson")],
    projectTooLarge: [QT_TRID_NOOP("workshop.words.cantBeRead"), QT_TRID_NOOP("workshop.words.itsProjectJsonIsOver")],
    badJson: [QT_TRID_NOOP("workshop.words.cantBeRead"), QT_TRID_NOOP("workshop.words.itsProjectJsonIsDamaged")],
    badFile: [QT_TRID_NOOP("workshop.words.cantBeRead"), QT_TRID_NOOP("workshop.words.itsVideosNameIsNot")],
    link: [QT_TRID_NOOP("workshop.words.outsideItsFolder"), QT_TRID_NOOP("workshop.words.itLinksOutOfThe")],
    missingFile: [
        QT_TRID_NOOP("workshop.words.videoMissing"),
        QT_TRID_NOOP("workshop.words.steamMayStillBeDownloading"),
    ],
    notVideo: [QT_TRID_NOOP("workshop.words.notAVideo"), QT_TRID_NOOP("workshop.words.islaPlaysMp4WebmAnd")],
    tooLarge: [QT_TRID_NOOP("workshop.words.tooLargeToPlay"), QT_TRID_NOOP("workshop.words.over1Gb")],
};

function reason(code) {
    const found = reasons[code] ?? [
        QT_TRID_NOOP("workshop.words.cantBePlayed"),
        QT_TRID_NOOP("workshop.words.islaCannotReadThisItem"),
    ];
    return found.map((line) => qsTrId(line));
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
