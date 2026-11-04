pragma Singleton

// Isla Files client: runs the isla-files core over stdio and shares its state (shelf, places, jobs, picks, Drive).

import QtQuick
import Quickshell
import qs.services.state
import qs.apps.files.core
import qs.services.core
import "core/format.js" as Format

// The island's side of isla-files (packages/isla-files, PROTOCOL.md): one
// core process for the whole shell, started with the shell (it owns the
// file manager and file chooser D-Bus names) and restarted if it exits.
// Views call `request` and listen to the signals; the shelf, the places,
// the in-island clipboard and file picks live here so every monitor shares
// them. The process, thumbnails, picks and jobs are in core/.
Singleton {
    id: root

    // ISLA_FILES_BIN runs a development build instead of the one on PATH.
    readonly property string binary: Quickshell.env("ISLA_FILES_BIN") || "isla-files"

    // The core answered `ready`. False before the first start, while it
    // restarts, and when it cannot run at all (then `failed` is set too and
    // pickers fall back to the desktop's dialog).
    property alias available: coreProcess.available
    property alias failed: coreProcess.failed
    property string home: Quickshell.env("HOME")

    property var places: []
    property int trashCount: 0
    property var shelf: []
    // Copy/Cut inside Files: paths and whether a paste moves them.
    property var clip: ({
            "paths": [],
            "cut": false
        })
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

    // Core events by name; the others are ignored.
    readonly property var eventHandlers: ({
            "ready": message => root.handleReady(message),
            "dirChanged": message => root.dirChanged(message.path),
            // The new list arrives as a change of `places`.
            "placesChanged": () => root.refreshPlaces(),
            "thumb": message => thumbnails.arrived(message),
            "searchResults": message => root.searchResults(message.search, message.hits, message.done),
            "job": message => root.handleJob(message),
            "shelfChanged": message => {
                root.shelf = message.items;
            },
            "printJob": message => root.printJob(message),
            "scanJob": message => root.scanJob(message),
            "show": message => root.show(message.how, message.paths),
            "pick": message => root.handlePick(message),
            "pickClosed": message => picks.dropPick(message.pick),
            "driveBackupsChanged": () => driveBackups.refresh(),
            "driveConnect": message => driveBackups.connectUpdate(message)
        })

    // Starts the core if it is not running yet. Cheap to call often.
    function start() {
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

    function fileUrl(path) {
        return Format.fileUrl(path);
    }

    // Home shortened to "~".
    function tilde(path) {
        return Format.tilde(path, home);
    }

    function baseName(path) {
        return Format.baseName(path);
    }

    function parentOf(path) {
        return Format.parentOf(path);
    }

    function formatSize(bytes) {
        return Format.formatSize(bytes);
    }

    // "09:14" today, "Yesterday", the weekday this week, "Sep 30" this
    // year, "Sep 30 2024" before.
    function formatDate(seconds) {
        return Format.formatDate(seconds);
    }

    function setClip(paths, cut) {
        clip = {
            "paths": paths.slice(),
            "cut": cut
        };
        request("clipboard", {
            "paths": paths,
            "cut": cut
        });
    }

    function refreshPlaces() {
        request("places", {}, (ok, result) => {
            if (ok) {
                root.places = result.places;
                root.trashCount = result.trashCount;
            }
        });
    }

    function refreshShelf() {
        request("shelf", {}, (ok, result) => {
            if (ok)
                root.shelf = result.items;
        });
    }

    function shelfAdd(paths) {
        request("shelfAdd", {
            "paths": paths
        });
    }

    function shelfRemove(paths) {
        request("shelfRemove", {
            "paths": paths
        });
    }

    function shelfClear() {
        request("shelfClear", {});
    }

    function onShelf(path) {
        return shelf.some(item => item.path === path);
    }

    // Opens Files on the focused monitor at folders or with items selected
    // (FileManager1): `how` is "folders" (opens paths[0]), "items" (its
    // parent, with the paths that live there selected) or "properties"
    // (items plus the properties of paths[0]). Inside a pick it moves the
    // picker instead.
    function show(how, paths) {
        // ShowFolders([]): just open Files.
        if (!paths || paths.length === 0) {
            if (pick === null)
                IslaState.openFiles();
            return;
        }
        const screen = pick !== null ? pick.screen : IslaState.targetScreen();
        showing = {
            "screen": screen,
            "how": how,
            "paths": paths
        };
        IslaState.openFiles(screen);
    }

    // Files at `path` (IPC openFilesAt): a folder opens there, a file opens
    // its folder with it selected. Takes "~" and file:// URIs.
    function openAt(path) {
        let target = String(path).trim();
        if (target.startsWith("file://"))
            target = decodeURIComponent(target.slice(7));
        if (target === "~" || target.startsWith("~/"))
            target = home + target.slice(1);
        if (target.length > 1 && target.endsWith("/"))
            target = target.replace(/\/+$/, "") || "/";
        if (!target.startsWith("/")) {
            console.warn("isla-files: openFilesAt wants an absolute path:", path);
            IslaState.openFiles();
            return;
        }
        request("stat", {
            "path": target
        }, (ok, result) => {
            if (ok)
                root.show(result.dir ? "folders" : "items", [target]);
            else
                root.show("folders", [root.parentOf(target)]);
        });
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

    function handleEvent(message) {
        if (eventHandlers.hasOwnProperty(message.event))
            eventHandlers[message.event](message);
    }

    function handleReady(message) {
        home = message.home;
        coreProcess.markReady();
        refreshPlaces();
        refreshShelf();
        driveBackups.refresh();
        ready();
    }

    function handleJob(message) {
        jobList.update(message);
        driveBackups.jobUpdate(message);
        // A copy to Drive changes the account's free space.
        if (message.kind === "driveCopy" && message.state !== "running")
            refreshPlaces();
        jobEvent(message);
    }

    function handlePick(message) {
        const spec = Object.assign({}, message);
        delete spec.event;
        picks.queuePick(spec);
    }

    CoreProcess {
        id: coreProcess

        binary: root.binary
        onEvent: message => root.handleEvent(message)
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
