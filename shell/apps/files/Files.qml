pragma Singleton

// Isla Files client: runs the isla-files core over stdio and shares its state (shelf, places, jobs, picks, Drive).

import QtQuick
import Quickshell
import qs.apps.files.core
import qs.apps.files.core.store
import qs.services.core
import qs.services.state

// The island's side of isla-files (packages/isla-files, PROTOCOL.md): one
// core process for the whole shell, started with the shell (it owns the
// file manager and file chooser D-Bus names) and restarted if it exits.
// Views call `request` and listen to the signals; the shelf, the places,
// the in-island clipboard and file picks live here so every monitor shares
// them. The process, thumbnails, picks and jobs are in core/; the shelf,
// places and formatting are in core/store/FilesStore.
FilesStore {
    id: root

    // ISLA_FILES_BIN runs a development build instead of the one on PATH.
    readonly property string binary: Quickshell.env("ISLA_FILES_BIN") || "isla-files" // i18n: not text

    // The core answered `ready`. False before the first start, while it
    // restarts, and when it cannot run at all (then `failed` is set too and
    // pickers fall back to the desktop's dialog).
    property alias available: coreProcess.available
    property alias failed: coreProcess.failed
    // Running and recently finished jobs by id, for the progress strip.
    property alias jobs: jobList.jobs
    // Google Drive: accounts, folder backups, sign in (core/DriveBackups.qml).
    property alias drive: driveBackups

    // Bumped (batched) when thumbnails arrive; bindings that show one read
    // it so they re-evaluate.
    property alias thumbRevision: thumbnails.revision

    signal ready
    signal dirChanged(string path)
    signal searchResults(int search, var hits, bool done)
    signal jobEvent(var job)
    signal printJob(var job)
    signal scanJob(var job)

    // The file pick on screen or null (see core/PickQueue.qml).
    property alias pick: picks.pick
    // A `show` request ({screen, how, paths}) for the Files view on
    // `screen`, which clears it once applied.
    property var showing: null

    core: coreProcess

    // Nix turned the Files app off: the core still serves the Viewer and
    // Capture (trash, copy, folders), started by their first request and
    // off the file manager and file chooser D-Bus names.
    readonly property bool appOff: IslaState.appsOffByNix.includes("files")

    // Whether the shell's own file pickers may be used.
    readonly property bool picks: available && !appOff

    // Starts the core if it is not running yet. Cheap to call often.
    function start() {
        // Off by Nix, nothing starts it ahead of a request.
        if (appOff)
            return;
        coreProcess.wanted = true;
    }

    // Sends `cmd` with `args`; `callback(ok, resultOrError)` runs with the
    // reply, and `onPart(items)` with each part before it (a paged
    // `list`). Requests made before the core is ready wait for it.
    function request(cmd, args, callback, onPart) {
        return coreProcess.request(cmd, args, callback, onPart);
    }

    // The thumbnail to show for `entry` ("" while there is none), asking
    // the core for it the first time. Bind with `Files.thumbRevision` in
    // the expression so it updates when it arrives. Drive files and packed
    // backups' get none: the core refuses them, and a refused path would
    // fail the whole batch it went in.
    function thumbFor(entry, size) {
        if (entry && driveBackups.isReadOnly(entry.path))
            return "";
        return thumbnails.thumbFor(entry, size);
    }

    // Whether thumbFor's answer for `entry` is final ("" then means none
    // can be made).
    function thumbSettled(entry) {
        return (!!entry && driveBackups.isReadOnly(entry.path)) || thumbnails.settled(entry);
    }

    // Opens Files at folders or items (see FilesRouter.show).
    function show(how, paths) {
        router.show(how, paths);
    }

    // Files at `path` (IPC openFilesAt), see FilesRouter.openAt.
    function openAt(path) {
        router.openAt(path);
    }

    // A pick made inside the shell (the web apps' saves and folder
    // uploads), shaped like the `pick` event; `callback(paths)` gets the
    // absolute paths or null. `returnTo` (a web app's id) reopens that app
    // on the same monitor once Files closes; `screen` picks the
    // monitor (default: the focused one). Returns the pick's id.
    function pickLocal(spec, callback) {
        return picks.pickLocal(spec, callback);
    }

    // Answers the pick on screen: `paths` (absolute) or null for cancel,
    // the filter in use, and the folder the user was in (remembered for
    // the next pick). Closes Files unless another pick is waiting.
    function answerPick(paths, filterIndex, folder) {
        picks.answerPick(paths, filterIndex, folder);
    }

    FilesRouter {
        id: router

        files: root
        core: coreProcess
        pickQueue: picks
        thumbs: thumbnails
        drive: driveBackups
        jobs: jobList
    }

    CoreProcess {
        id: coreProcess

        binary: root.binary
        environment: root.appOff ? ({
                "ISLA_FILES_NO_BUS": "1" // i18n: not text
            }) : ({})
        onEvent: message => router.handleEvent(message)
        onStopped: {
            thumbnails.forgetQueued();
            picks.dropCorePicks();
        }
    }

    Thumbnails {
        id: thumbnails

        core: coreProcess
    }

    PickQueue {
        id: picks

        core: coreProcess
        places: root.places
        home: root.home
    }

    JobList {
        id: jobList
    }

    DriveBackups {
        id: driveBackups

        core: coreProcess
        places: root.places
    }
}
