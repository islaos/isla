// One folder's listing from the core, in the core's sort order with folders first, reloaded in place on change.
import QtQuick
import qs.apps.files
import qs.services.state
import "../cloud/drive-paths.js" as DrivePaths
import "folder/folder-io.js" as FolderIo
import "folder/folder-rows.js" as FolderRows

// One folder's listing for the Desk: asks the core for `path` (an absolute
// directory, `recent:`, `trash:` or a Google Drive folder,
// `drive:<remote>/...`) sorted by `sortKey` with folders first, and
// reloads in place when the core says the folder changed. A
// sort change asks the core to reorder the listing it keeps (`sort`), so
// the GUI thread never compares names. A big folder comes in parts
// (`page` entries per line), each parsed on its own, so no single parse
// holds the GUI thread for long.
QtObject {
    id: model

    property string path: ""
    property bool hidden: false
    // "name", "modified", "size" or "kind".
    property string sortKey: "name"
    property bool sortDesc: false
    // Entries for which this returns false stay out of `entries` (a file
    // pick's filter); null keeps all.
    property var filter: null

    property var entries: []
    property bool loading: false
    property string error: ""
    property real free: 0
    property real total: 0
    property bool writable: false
    // Bumped on every reply so views can tell a reload (keep scroll and
    // selection) from a new folder.
    property int revision: 0

    readonly property bool isTrash: path === "trash:"
    readonly property bool isRecent: path === "recent:"
    // A Google Drive folder: no watch (the core may answer from its cache
    // and send `dirChanged` once it read the folder again), read only for
    // the local operations.
    readonly property bool isDrive: DrivePaths.isDrive(path)
    readonly property bool isVirtual: isTrash || isRecent || isDrive
    // The account a Drive folder is in: its remote, its place (label,
    // space, state) and its label.
    readonly property string driveRemote: DrivePaths.remoteOf(path)
    readonly property var drivePlace: isDrive ? Files.places.find(p => p.kind === "cloud" && p.device === driveRemote) || null : null
    readonly property string driveLabel: drivePlace ? drivePlace.name : driveRemote
    // Why a Drive folder could not be listed: "signedOut", "offline", or
    // "" (listed, or rclone's own message in `error`).
    readonly property string driveError: isDrive && error.startsWith("drive:") ? error.slice(6) : ""
    // A folder of an account's packed backups (its restic mount): local
    // paths, read only; the account it belongs to.
    readonly property bool isPacked: Files.drive.packed.isPacked(path)
    readonly property string packedRemote: Files.drive.packed.remoteOf(path)

    // The name a listing shows for an entry: an account's packed backups
    // in Drive, Isla's backups and their versions under the mount.
    function displayName(entry) {
        if (entry.packed && isDrive)
            return qsTrId("files.folderModel.packedBackups");
        return isPacked ? Files.drive.packed.entryName(path, entry.name) : entry.name;
    }

    // The backup badge an entry wears (Files.drive.badgeFor), or null: a
    // local folder that is backed up; in Drive, a backup's folder (its
    // source's state, the green cloud before any is known).
    function backupBadge(entry) {
        if (!entry.dir)
            return null;
        if (isDrive)
            return entry.backup ? Files.drive.badgeFor(entry.backup.source) || {
                "state": "done",
                "glyph": "cloudCheck",
                "color": Theme.success,
                "tip": ""
            } : null;
        return isVirtual ? null : Files.drive.badgeFor(entry.path);
    }

    // A reply for this request id is the one that counts; older ones are
    // dropped so fast navigation never shows a stale folder.
    property int pendingId: -1
    property int sortId: -1
    // The sort the current listing has or was last asked for, so a sort
    // change that ends where it started asks nothing.
    property string sortedAs: ""
    // The listing as the core sent it, its id for `sort` ("" for none), and
    // the same entries in the current sort.
    property var raw: []
    property string listing: ""
    property var ordered: []
    // A listing that arrived while the sort changed is announced (`loaded`)
    // once its rows are in that sort: whether it was a reload, else null.
    property var pendingLoaded: null

    signal loaded(bool reload)

    readonly property var blank: FolderRows.blank

    // A restarted core keeps no listing: read the folder again.
    readonly property Connections coreWatch: Connections {
        target: Files

        function onReady() {
            if (model.listing !== "")
                model.reload();
        }
    }

    function sortArg() {
        return {
            "key": sortKey,
            "desc": sortDesc
        };
    }

    function load(newPath) {
        FolderIo.load(model, Files, newPath);
    }

    function announce(reload) {
        revision++;
        loaded(reload);
    }

    function reload() {
        if (path !== "")
            load(path);
    }

    // The entry at `i`, or a blank one past the end (a row whose index a
    // shorter listing has not reached yet).
    function at(i) {
        return entries[i] ?? blank;
    }

    function sortName() {
        return sortKey + (sortDesc ? " desc" : ""); // i18n: not text
    }

    // The time the date column shows: deletion in the trash, last use in
    // recent files, else modification.
    function timeOf(entry) {
        if (isTrash)
            return entry.deleted || entry.mtime;
        if (isRecent)
            return entry.used || entry.mtime;
        return entry.mtime;
    }

    // The listing in the current sort, from the core's kept copy; one it no
    // longer keeps, or that does not match, is read again.
    function resort() {
        FolderIo.resort(model, Files);
    }

    function refilter() {
        const keep = filter;
        let next = keep ? ordered.filter(keep) : ordered;
        if (isPacked)
            next = next.filter(e => Files.drive.packed.shows(path, e.name));
        // A new array resets the views (delegates, an open rename field),
        // so a reload that changed nothing keeps the old one.
        if (!FolderRows.same(entries, next))
            entries = next;
    }

    // A key and a direction changed together ask once.
    onSortKeyChanged: Qt.callLater(resort)
    onSortDescChanged: Qt.callLater(resort)
    onFilterChanged: refilter()
    onHiddenChanged: reload()
}
