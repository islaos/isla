pragma ComponentBehavior: Bound

// The Desk's content: the folder's backup strip over the folder as a list or grid (or why it is empty), the search panel or the scanner; takes the keys.
import QtQuick
import qs.apps.files
import qs.apps.files.browser
import qs.apps.files.cloud
import qs.apps.files.drive
import qs.apps.files.scan
import qs.apps.files.search
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// A plain Item, not a FocusScope: forceActiveFocus must land on it, not
// on whichever child had focus last (a list delegate would let ListView
// eat the arrow keys).
Item {
    id: content

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    // The list or grid on screen, and the grid's columns (arrow keys).
    readonly property Flickable activeView: IslaState.filesView === "grid" ? grid.view : list.view
    readonly property int columns: grid.columns
    readonly property alias search: search

    // The scanner takes the keys first while it is up.
    function scanKey(event) {
        const scan = scanner.item as ScanView;
        return scan !== null && scan.handleKey(event);
    }

    focus: true

    Keys.onPressed: event => {
        content.desk.keyed = true;
        if (content.desk.shortcuts.handleKey(event))
            event.accepted = true;
    }

    readonly property bool listing: !desk.searching && !desk.scanning

    // The folder's backup, or the backup a Drive folder holds; no height
    // when there is none.
    BackupStrip {
        id: strip

        width: parent.width
        height: visible ? implicitHeight : 0
        visible: content.listing && implicitHeight > 0
        folderPath: content.desk.folder.path
        desk: content.desk
    }

    FileList {
        id: list

        anchors.fill: parent
        anchors.topMargin: strip.height
        visible: content.listing && active
        active: IslaState.filesView !== "grid"
        desk: content.desk
        bandEnabled: !content.desk.pick.picking || content.desk.pick.many
    }

    FileGrid {
        id: grid

        anchors.fill: parent
        anchors.topMargin: strip.height
        visible: content.listing && active
        active: IslaState.filesView === "grid"
        desk: content.desk
        bandEnabled: !content.desk.pick.picking || content.desk.pick.many
    }

    // Placeholders of the real layout while the first listing is read.
    FolderSkeleton {
        anchors.fill: parent
        anchors.topMargin: strip.height
        visible: content.listing && content.desk.folder.loading && content.desk.folder.entries.length === 0 && !Files.failed
        grid: IslaState.filesView === "grid"
    }

    // A Drive folder that could not be listed: signed out, or offline.
    DrivePanel {
        anchors.centerIn: parent
        visible: content.listing && (content.desk.folder.driveError === "signedOut" || content.desk.folder.driveError === "offline")
        desk: content.desk
    }

    // Empty folder, error, or the core missing; a third of the way down
    // the body, as the mock sits it.
    EmptyState {
        id: empty

        readonly property FolderModel folder: content.desk.folder
        readonly property bool broken: Files.failed || folder.error !== ""

        anchors.horizontalCenter: parent.horizontalCenter
        y: 110
        width: Math.min(parent.width - 40, 360)
        visible: content.listing && folder.entries.length === 0 && (!folder.loading || Files.failed) && folder.driveError !== "signedOut" && folder.driveError !== "offline"
        danger: broken
        glyphCode: broken ? 0xF0A4C : (folder.isTrash ? 0xF0A7A : (folder.isRecent ? 0xF0150 : 0xF0256))
        title: Files.failed ? qsTrId("files.deskContent.filesCouldNotStart") : (folder.error !== "" ? qsTrId("files.deskContent.couldNotOpenThisFolder") : (folder.isTrash ? qsTrId("files.deskContent.theTrashIsEmpty") : (folder.isRecent ? qsTrId("files.deskContent.nothingOpenedRecently") : qsTrId("files.deskContent.thisFolderIsEmpty"))))
        body: Files.failed ? qsTrId("files.deskContent.itsHelperIslaFilesIs") : (folder.error !== "" ? folder.error : (folder.isTrash ? qsTrId("files.deskContent.whatYouDeleteWaitsHere") : (folder.isRecent ? "" : qsTrId("files.deskContent.dropFilesHereFromAnywhere"))))
        action: folder.error !== "" && !Files.failed ? qsTrId("files.deskContent.tryAgain") : (!broken && !folder.isTrash && !folder.isRecent && content.desk.ops.canWrite() ? qsTrId("files.deskContent.newFolder") : "")
        actionGlyph: folder.error !== "" ? FileIcons.refresh : FileIcons.newFolder
        onActivated: folder.error !== "" ? folder.reload() : content.desk.ops.newFolder()
    }

    SearchPanel {
        id: search

        anchors.fill: parent
        visible: content.desk.searching
        desk: content.desk
    }

    Loader {
        id: scanner

        anchors.fill: parent
        active: content.desk.scanning

        sourceComponent: ScanView {
            folder: content.desk.folder.path.startsWith("/") && content.desk.folder.writable ? content.desk.folder.path : Files.home + "/Documents"
            onOpenFolder: path => content.desk.navigate(path)
            onClosed: {
                content.desk.scanning = false;
                content.desk.refocus();
            }
        }
    }
}
