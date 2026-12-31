// A web page's file dialogs, answered by the island's picker, Isla Files or the desktop's dialog.
import QtQuick
import QtQuick.Dialogs
import QtWebEngine
import Quickshell
import qs.apps.files

// Who answers a page's file dialog: an open goes to the island's own picker
// under the pill (files/PickerTray, `pickRequest`; the panel stays open
// meanwhile); saves and folder uploads to Isla Files' picker
// (Files.pickLocal), which brings the app back after; and any request to the
// desktop's dialog (GTK portal) while isla-files is unavailable. The last
// two are `pendingFile` until the user answers.
Scope {
    id: root

    // The web app (its appId) Files reopens after its pick, and the
    // monitor it is on.
    property string returnTo
    property string screen
    // The window the desktop's dialogs belong to.
    property var parentWindow: null

    property FileDialogRequest pendingFile: null
    property FileDialogRequest pickRequest: null
    readonly property bool pickMultiple: pickRequest !== null && pickRequest.mode === FileDialogRequest.FileModeOpenMultiple

    // Globs for the MIME types an <input type=file accept=...> names. An
    // unknown type shows every file rather than hide what the page takes.
    readonly property var mimeGlobs: ({
            "image/*": ["*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.heic", "*.avif", "*.bmp"],
            "video/*": ["*.mp4", "*.mkv", "*.webm", "*.mov", "*.3gp"],
            "video/mp4": ["*.mp4"],
            "video/3gpp": ["*.3gp"],
            "video/quicktime": ["*.mov"],
            "audio/*": ["*.mp3", "*.ogg", "*.opus", "*.m4a", "*.wav", "*.aac"]
        })

    function nameFilters(types) {
        const globs = [];
        for (const type of types) {
            if (type.startsWith("."))
                globs.push("*" + type);
            else if (mimeGlobs[type])
                globs.push(...mimeGlobs[type]);
            else
                return [];
        }
        return globs.length > 0 ? [qsTrId("web.fileRequests.supportedFiles").arg([...new Set(globs)].join(" ")), qsTrId("web.fileRequests.allFiles")] : [];
    }

    // The Files pick (Files.pickLocal) for a save or folder upload. A save's
    // suggestion may be a bare name or a full path.
    function localPickSpec(request) {
        const save = request.mode === FileDialogRequest.FileModeSave;
        const suggested = save ? String(request.defaultFileName || "") : "";
        const slash = suggested.lastIndexOf("/");
        return {
            "mode": save ? "save" : "open",
            "directory": !save,
            "title": save ? qsTrId("web.fileRequests.saveFile") : qsTrId("web.fileRequests.uploadAFolder"),
            "acceptLabel": save ? "" : qsTrId("web.fileRequests.upload"),
            "name": slash >= 0 ? suggested.slice(slash + 1) : suggested,
            "folder": slash > 0 ? suggested.slice(0, slash) : "",
            "screen": screen,
            "returnTo": returnTo
        };
    }

    function answerFile(files) {
        const request = pendingFile;
        pendingFile = null;
        if (request === null)
            return;
        if (files === null)
            request.dialogReject();
        else
            request.dialogAccept(files.map(url => decodeURIComponent(String(url).replace(/^file:\/\//, ""))));
    }

    // The island picker's answer: plain paths in pick order, or null.
    function answerPick(paths) {
        const request = pickRequest;
        pickRequest = null;
        if (request === null)
            return;
        if (paths === null)
            request.dialogReject();
        else
            request.dialogAccept(paths);
    }

    function open(request) {
        request.accepted = true;
        if (pendingFile !== null)
            answerFile(null);
        if (pickRequest !== null)
            answerPick(null);
        const opens = request.mode === FileDialogRequest.FileModeOpen || request.mode === FileDialogRequest.FileModeOpenMultiple;
        if (opens && Files.picks) {
            pickRequest = request;
            return;
        }
        pendingFile = request;
        if (Files.picks && (request.mode === FileDialogRequest.FileModeSave || request.mode === FileDialogRequest.FileModeUploadFolder))
            pickInFiles(request);
        else
            openDesktopDialog(request);
    }

    // Saves and folder uploads: Isla Files' own picker, the app back after.
    function pickInFiles(request) {
        Files.pickLocal(localPickSpec(request), paths => {
            if (root.pendingFile !== request)
                return;
            root.pendingFile = null;
            if (paths === null)
                request.dialogReject();
            else
                request.dialogAccept(paths);
        });
    }

    function openDesktopDialog(request) {
        if (request.mode === FileDialogRequest.FileModeUploadFolder) {
            folderDialog.open();
            return;
        }
        fileDialog.fileMode = request.mode === FileDialogRequest.FileModeSave ? FileDialog.SaveFile : request.mode === FileDialogRequest.FileModeOpenMultiple ? FileDialog.OpenFiles : FileDialog.OpenFile;
        fileDialog.nameFilters = nameFilters(request.acceptedMimeTypes);
        // Only a save has a file to suggest; open modes refuse a missing one.
        if (request.mode === FileDialogRequest.FileModeSave && request.defaultFileName)
            fileDialog.selectedFile = "file://" + request.defaultFileName;
        fileDialog.open();
    }

    FileDialog {
        id: fileDialog

        parentWindow: root.parentWindow
        onAccepted: root.answerFile(selectedFiles)
        onRejected: root.answerFile(null)
    }

    FolderDialog {
        id: folderDialog

        parentWindow: root.parentWindow
        onAccepted: root.answerFile([selectedFolder])
        onRejected: root.answerFile(null)
    }
}
