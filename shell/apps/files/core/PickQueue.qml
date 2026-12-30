// File picks: the one on screen, the ones waiting, their answers and cancels.

import QtQuick
import Quickshell
import qs.apps.viewer
import qs.services.core
import qs.services.state

// File picks (PROTOCOL.md `pick`, or pickLocal): the one on screen or
// null, and the ones waiting for it to be answered. A pick is the
// request's fields plus `screen`, the output its Files view opened on;
// local ones (negative `pick`) carry `callback` and maybe `returnTo`.
Scope {
    id: picks

    required property CoreProcess core
    // Where picks without a folder of their own may start.
    required property var places
    required property string home

    property var pick: null
    property var pickQueue: []
    property int nextLocalPick: -1
    // The folder the last answered pick was in, where picks without a
    // folder of their own start.
    property string lastPickFolder: ""

    // A pick made inside the shell, shaped like the `pick` event;
    // `callback(paths)` gets the absolute paths or null. Returns its id.
    function pickLocal(spec, callback) {
        const id = nextLocalPick--;
        queuePick(Object.assign({}, spec, {
            "pick": id,
            "callback": callback
        }));
        return id;
    }

    function queuePick(spec) {
        if (pick === null)
            beginPick(spec);
        else
            pickQueue = pickQueue.concat([spec]);
    }

    function beginPick(spec) {
        const screen = IslaState.targetScreen(spec.screen);
        const mode = spec.mode === "save" || spec.mode === "saveFiles" ? spec.mode : "open";
        const filters = Array.isArray(spec.filters) ? spec.filters : [];
        const filter = spec.filter >= 0 && spec.filter < filters.length ? spec.filter : -1;
        pick = Object.assign({}, spec, {
            "screen": screen,
            "mode": mode,
            "title": spec.title || "",
            "acceptLabel": spec.acceptLabel || "",
            "multiple": mode === "open" && spec.multiple === true,
            "directory": mode === "open" && spec.directory === true,
            "filters": filters,
            "filter": filter,
            "name": spec.name || "",
            "files": spec.files || [],
            "folder": pickStartFolder(spec, mode)
        });
        IslaState.openFiles(screen);
    }

    // The request's folder, else the last one picked from, else Downloads
    // for a save, Recent for opening files, home for folders.
    function pickStartFolder(spec, mode) {
        if (spec.folder)
            return spec.folder;
        if (lastPickFolder !== "")
            return lastPickFolder;
        if (mode === "save") {
            const downloads = places.find(p => p.icon === "downloads" && p.path);
            return downloads ? downloads.path : home;
        }
        return mode === "open" && spec.directory !== true ? "recent:" : home;
    }

    // Answers the pick on screen: `paths` (absolute) or null for cancel,
    // the filter in use, and the folder the user was in (remembered for
    // the next pick). Closes Files unless another pick is waiting.
    function answerPick(paths, filterIndex, folder) {
        const done = pick;
        if (done === null)
            return;
        if (paths !== null && folder && folder.startsWith("/"))
            lastPickFolder = folder;
        pick = null;
        if (done.pick < 0) {
            if (done.callback)
                done.callback(paths);
        } else {
            core.request("pickAnswer", {
                "pick": done.pick,
                "paths": paths,
                "filter": filterIndex === undefined ? done.filter : filterIndex
            });
        }
        afterPick(done);
    }

    // The pick `done` is over: the next waiting one takes the view, else
    // Files closes and a local pick's app comes back, unless something
    // else opened meanwhile (the cancel came from opening it).
    function afterPick(done) {
        if (pickQueue.length > 0) {
            const next = pickQueue[0];
            pickQueue = pickQueue.slice(1);
            Qt.callLater(() => picks.beginPick(next));
            return;
        }
        if (IslaState.filesScreen === done.screen)
            IslaState.closeFiles();
        if (!done.returnTo)
            return;
        Qt.callLater(() => {
            if (picks.pick !== null || IslaState.launcherOpen || IslaState.filesScreen !== "" || IslaState.spotifyScreen !== "" || Viewer.screen !== "" || IslaState.webApps.some(app => IslaState[app + "Screen"] !== "")) // i18n: not text
                return;
            if (IslaState.webApps.includes(done.returnTo))
                IslaState.openWebApp(done.returnTo, done.screen);
        });
    }

    // The app gave up on a pick (or the core went away): it goes without
    // an answer.
    function dropPick(id) {
        if (pick !== null && pick.pick === id) {
            const done = pick;
            pick = null;
            afterPick(done);
        } else {
            pickQueue = pickQueue.filter(p => p.pick !== id);
        }
    }

    // The core's picks died with it; local ones carry on.
    function dropCorePicks() {
        pickQueue = pickQueue.filter(p => p.pick < 0);
        if (pick !== null && pick.pick >= 0)
            dropPick(pick.pick);
    }

    // Closing the Files view a pick is on (Esc, a click outside, Super+E,
    // another app opening) cancels the pick.
    Connections {
        target: IslaState

        function onFilesScreenChanged() {
            if (picks.pick !== null && IslaState.filesScreen !== picks.pick.screen) // i18n: not text
                picks.answerPick(null);
        }
    }
}
