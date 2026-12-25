// Annotate's state changes that touch several properties at once (a session's start and end, Undo, the crop steps), as functions of the Annotate singleton `s`.
.pragma library

// Resets the session state for a new session on `screenName`.
function begin(s, screenName, path, stage, replace, target) {
    s.file = path || "";
    s.target = replace && s.file !== "" ? target || s.file : "";
    s.replace = s.target !== "";
    s.stage = stage || "draw";
    s.frozen = true;
    s.copied = false;
    s.strokes = 0;
    s.pixels = 0;
    s.lastStroke = 0;
    s.crop = Qt.rect(0, 0, 0, 0);
    s.crops = [];
    s.phase = "capturing";
    s.screen = screenName;
}

// Clears everything a session set, back to closed.
function clear(s) {
    s.islandHidden = false;
    s.phase = "";
    s.screen = "";
    s.file = "";
    s.target = "";
    s.replace = false;
    s.stage = "draw";
    s.probe = null;
}

// Undo takes a crop back once no stroke newer than it remains; otherwise
// the layer undoes a stroke.
function undo(s) {
    if (s.phase !== "drawing" || s.stage !== "draw") return;
    const last = s.crops[s.crops.length - 1];
    if (last && s.lastStroke <= last.last) {
        s.crop = last.rect;
        s.crops = s.crops.slice(0, -1);
    } else {
        s.undoAsked();
    }
}

function beginCrop(s) {
    if (!s.idle || s.stage !== "draw") return;
    s.frozen = true;
    s.cropRatio = 0;
    s.cropDraft = s.crop;
    s.stage = "crop";
}

function applyCrop(s) {
    if (s.stage !== "crop") return;
    if (s.cropDraft.width >= 1 && s.cropDraft.height >= 1) {
        // A copy: a rect read off a property stays bound to it.
        const was = Qt.rect(s.crop.x, s.crop.y, s.crop.width, s.crop.height);
        s.crops = s.crops.concat([
            {
                rect: was,
                last: s.lastStroke,
            },
        ]);
        s.crop = s.cropDraft;
    }
    s.stage = "draw";
}

// Records a saved PNG with the file's identity, keeping the last 32.
function remember(s, path, identity) {
    s.lastSaved = path;
    s.saved = s.saved
        .filter((x) => x.path !== path)
        .concat([
            {
                path: path,
                identity: identity,
            },
        ])
        .slice(-32);
}
