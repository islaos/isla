// What the user does in SetupSheet: pick another Drive folder, change the mode, save the backup.
import QtQuick
import qs.apps.files
import "setup-draft.js" as Draft

QtObject {
    id: actions

    // The SetupSheet this acts on, and the probe that answers about its folders.
    required property var sheet
    required property var probe

    // Chooses the Google account `device`.
    function account(device) {
        sheet.remote = device;
        probe.look();
    }

    // Asks for another folder in Drive.
    function change() {
        sheet.picker.pick(sheet.remote, Files.parentOf("/" + sheet.dest).slice(1), qsTrId("files.setupActions.putHere").arg(sheet.name), (pickedRemote, dir) => {
            actions.sheet.remote = pickedRemote;
            actions.sheet.dest = (dir ? dir + "/" : "") + actions.sheet.name;
            actions.sheet.picked = true;
            actions.probe.look();
        });
    }

    // A backup leaving Packed gets a folder of its own again (Packed's
    // `dest` is the account's repository).
    function choose(next) {
        if (next !== "packed" && sheet.dest === sheet.packedDest) {
            sheet.dest = Files.drive.defaultDest(sheet.source);
            sheet.picked = true;
            probe.look();
        }
        sheet.mode = next;
    }

    function submit() {
        if (sheet.remote === "" || sheet.saving)
            return;
        const draft = Draft.draft(sheet);
        sheet.error = "";
        if (sheet.mode === "mirror" && sheet.wasMode !== "mirror") {
            sheet.open = false;
            sheet.mirror.check(draft, true, () => actions.persist(draft), text => actions.sheet.fail(text));
        } else {
            persist(draft);
        }
    }

    function persist(draft) {
        sheet.saving = true;
        Files.drive.save(draft, (ok, saved) => {
            actions.sheet.saving = false;
            if (!ok) {
                actions.sheet.fail(qsTrId("files.setupActions.couldNotSaveTheBackup").arg(saved));
                return;
            }
            actions.sheet.open = false;
            if (!draft.id)
                Files.drive.run(saved.id);
        });
    }
}
