// The dim note after a list row's name: where a recent file lives, where a trashed one came from, or what a Drive folder backs up.
import QtQuick
import qs.apps.files.widgets
import qs.apps.files
import qs.services.demo
import qs.services.state
import "../../../../services/i18n/fill.js" as Fill

// The note says where a recent file lives or where a trashed one came
// from; in Drive, which folder of this computer a backup folder is fed
// by, or what Older versions holds. Empty means nothing to show.
Text {
    id: note

    required property var folder
    required property var entry
    required property bool selected
    required property bool renaming
    readonly property string value: folder.isDrive ? driveNote() : (folder.isPacked ? Files.tilde(Files.drive.packed.sourceNote(folder.path, entry.name)) : (folder.isVirtual ? Files.tilde(folder.isTrash ? Files.parentOf(entry.origin || "") : entry.parent) : ""))

    function modeWord(mode) {
        //: Backup modes, inside "Backup of <folder>, <mode> every night".
        const words = {
            "copy": qsTrId("files.rowNote.copy"),
            "mirror": qsTrId("files.rowNote.mirror"),
            "packed": qsTrId("files.rowNote.packed")
        };
        return words[mode] || mode;
    }

    function driveNote() {
        if (entry.olderVersions)
            return qsTrId("files.rowNote.removedAndReplacedFilesBy");
        if (entry.packed)
            return Files.drive.backups.filter(b => b.mode === "packed" && b.remote === folder.driveRemote).map(b => Files.baseName(b.source)).join(", ");
        const backup = entry.backup;
        if (!backup)
            return "";
        const kept = Files.drive.backups.find(b => b.id === backup.id);
        const nightly = !kept || kept.daily !== "";
        const sentence = nightly ? qsTrId("files.rowNote.backupOfEveryNight") : qsTrId("files.rowNote.backupOfWhenAsked");
        return Fill.fill(sentence, [Files.tilde(backup.source), modeWord(backup.mode)]);
    }

    anchors.verticalCenter: parent.verticalCenter
    visible: !renaming && value !== ""
    text: value
    elide: folder.isDrive ? Text.ElideRight : Text.ElideLeft
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    color: selected ? Theme.inkDim : Theme.inkFaint
    renderType: Theme.textRendering
    layer.enabled: !Demo.reveals(entry.origin || entry.path)
    layer.effect: DemoBlur {}
}
