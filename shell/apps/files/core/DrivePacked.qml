// Packed backups for Files.drive: the restic mounts the core serves, the paths under them, and keeping them up while shown.
import QtQuick
import Quickshell
import qs.services.core
import "../cloud/packed-paths.js" as PackedPaths
import "format.js" as Format

// Each account's packed backups mount at `<root>/<remote>` (PROTOCOL.md,
// "Packed backups"); `root` is the folder above the mount paths the core
// answers, $XDG_RUNTIME_DIR/isla/packed until the first. The core stops a
// mount 10 minutes after the last `drivePackedMount`, so a Desk starting to
// show a path under one (`visit`) asks at once, then every 60 s while it
// shows it.
Scope {
    id: packed

    required property CoreProcess core
    required property var backups

    property string root: Quickshell.env("XDG_RUNTIME_DIR") + "/isla/packed" // i18n: not text
    // What each Desk on screen shows under a mount: [{owner, path}].
    property var visits: []
    // The remotes whose mount answered this session: remote -> true.
    property var mounted: ({})

    // `callback(ok, mountPathOrError)`.
    function mount(remote, callback) {
        core.request("drivePackedMount", {
            "remote": remote
        }, (ok, result) => {
            if (ok) {
                packed.root = Format.parentOf(result.path);
                packed.mounted = Object.assign({}, packed.mounted, {
                    [remote]: true
                });
            }
            if (callback)
                callback(ok, ok ? result.path : result);
        });
    }

    function isPacked(path) {
        return PackedPaths.parse(path, root) !== null;
    }

    function remoteOf(path) {
        const p = PackedPaths.parse(path, root);
        return p ? p.remote : "";
    }

    // The packed backup whose snapshots carry the tag `name`
    // ("isla-<id>"), or null.
    function backupForTag(name) {
        const id = PackedPaths.idOfTag(name);
        return id ? backups.find(b => b.id === id && b.mode === "packed") || null : null;
    }

    function sourceOf(tag) {
        const backup = backupForTag(tag);
        return backup ? backup.source : "";
    }

    // The latest version of `backup`, at its backed up folder.
    function pathFor(backup) {
        return root + "/" + backup.remote + "/tags/isla-" + backup.id + "/latest" + backup.source;
    }

    function entered(path) {
        return PackedPaths.entered(path, root, sourceOf);
    }

    function parentOf(path) {
        return PackedPaths.parentOf(path, root, sourceOf);
    }

    function crumbs(path, label, glyph) {
        return PackedPaths.crumbs(path, root, label, glyph, sourceOf);
    }

    function entryName(dir, name) {
        return PackedPaths.entryName(dir, root, name, sourceOf);
    }

    function shows(dir, name) {
        return PackedPaths.shows(dir, root, name);
    }

    function sourceNote(dir, name) {
        return PackedPaths.sourceNote(dir, root, name, sourceOf);
    }

    // `owner` (a Desk) now shows `path`, "" when it is off screen. A mount
    // stopped while it was hidden starts again as it shows.
    function visit(owner, path) {
        const before = visits.find(v => v.owner === owner);
        const next = visits.filter(v => v.owner !== owner);
        if (isPacked(path)) {
            next.push({
                "owner": owner,
                "path": path
            });
            if (!before || remoteOf(before.path) !== remoteOf(path))
                mount(remoteOf(path), null);
        }
        visits = next;
    }

    Timer {
        interval: 60000
        repeat: true
        running: packed.visits.length > 0
        onTriggered: {
            const remotes = new Set(packed.visits.map(v => packed.remoteOf(v.path)));
            for (const remote of remotes)
                packed.mount(remote, null);
        }
    }
}
