// Routes the isla-files core's events to the Files singleton and opens Files on a folder or an item.
import QtQuick
import Quickshell
import qs.services.state

// One per `Files`: `handleEvent` turns a core event into the signals,
// state and sub-objects of the singleton (`files`), and `show` and
// `openAt` bring the Files view up on a path.
QtObject {
    id: router

    // The Files singleton and the objects its events reach.
    required property var files
    required property var core
    required property var pickQueue
    required property var thumbs
    required property var drive
    required property var jobs

    // Core events by name; the others are ignored.
    readonly property var eventHandlers: ({
            "ready": message => router.handleReady(message),
            "dirChanged": message => router.files.dirChanged(message.path),
            // The new list arrives as a change of `places`.
            "placesChanged": () => router.files.refreshPlaces(),
            "thumb": message => router.thumbs.arrived(message),
            "searchResults": message => router.files.searchResults(message.search, message.hits, message.done),
            "job": message => router.handleJob(message),
            "shelfChanged": message => {
                router.files.shelf = message.items;
            },
            "printJob": message => router.files.printJob(message),
            "scanJob": message => router.files.scanJob(message),
            "show": message => router.show(message.how, message.paths),
            "pick": message => router.handlePick(message),
            "pickClosed": message => router.pickQueue.dropPick(message.pick),
            "driveBackupsChanged": () => router.drive.refresh(),
            "driveConnect": message => router.drive.connectUpdate(message)
        })

    function handleEvent(message) {
        if (eventHandlers.hasOwnProperty(message.event))
            eventHandlers[message.event](message);
    }

    function handleReady(message) {
        files.home = message.home;
        core.markReady();
        files.refreshPlaces();
        files.refreshShelf();
        drive.refresh();
        files.ready();
    }

    function handleJob(message) {
        jobs.update(message);
        drive.jobUpdate(message);
        // A copy to Drive changes the account's free space.
        if (message.kind === "driveCopy" && message.state !== "running")
            files.refreshPlaces();
        files.jobEvent(message);
    }

    function handlePick(message) {
        const spec = Object.assign({}, message);
        delete spec.event;
        pickQueue.queuePick(spec);
    }

    // Opens Files on the focused monitor at folders or with items selected
    // (FileManager1): `how` is "folders" (opens paths[0]), "items" (its
    // parent, with the paths that live there selected) or "properties"
    // (items plus the properties of paths[0]). Inside a pick it moves the
    // picker instead.
    function show(how, paths) {
        // Without the app, the desktop's own handler opens the folders.
        if (files.appOff) {
            const all = paths && paths.length > 0 ? paths : [files.home];
            const folders = how === "items" ? all.map(p => files.parentOf(p)) : all;
            for (const folder of new Set(folders))
                Quickshell.execDetached(["xdg-open", folder]);
            return;
        }
        // ShowFolders([]): just open Files.
        if (!paths || paths.length === 0) {
            if (files.pick === null)
                IslaState.openFiles();
            return;
        }
        const screen = files.pick !== null ? files.pick.screen : IslaState.targetScreen();
        files.showing = {
            "screen": screen,
            "how": how,
            "paths": paths
        };
        IslaState.openFiles(screen);
    }

    // An absolute path from what a caller gave: file:// URLs, ~ and a
    // trailing slash resolved; "" when it is not absolute.
    function absolute(path) {
        const text = String(path).trim();
        const plain = text.startsWith("file://") ? decodeURIComponent(text.slice(7)) : text;
        const home = plain === "~" || plain.startsWith("~/") ? files.home + plain.slice(1) : plain;
        const target = home.length > 1 ? home.replace(/\/+$/, "") || "/" : home;
        return target.startsWith("/") ? target : "";
    }

    // Files at `path` (IPC openFilesAt): a folder opens there, a file opens
    // its folder with it selected. Takes "~" and file:// URIs.
    function openAt(path) {
        const target = absolute(path);
        if (target === "") {
            console.warn("isla-files: openFilesAt wants an absolute path:", path); // i18n: not text
            IslaState.openFiles();
            return;
        }
        core.request("stat", {
            "path": target
        }, (ok, result) => {
            if (ok)
                router.show(result.dir ? "folders" : "items", [target]);
            else
                router.show("folders", [files.parentOf(target)]);
        });
    }
}
