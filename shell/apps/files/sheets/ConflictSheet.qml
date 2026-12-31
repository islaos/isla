// Sheet for a job's name conflict: Replace, Skip or Keep both, once or for all.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

// A copy, move, extract or compress found a file with the same name at the
// destination: shows both (size, date) and answers the job with `resolve`:
// Replace, Skip or Keep both (the core names the copy "name (2).ext"), once
// or for every conflict left in the job. In demo mode the name and folder
// blur outside ~/Demo (the thumbnails blur on their own).
Sheet {
    id: sheet

    // The job event in `conflict` state (with `source` and `target`).
    property var job: null
    property bool all: false
    readonly property var source: job ? job.source : null
    readonly property var target: job ? job.target : null
    readonly property bool veiled: !!target && !Demo.reveals(target.path)

    function answer(action) {
        if (!job)
            return;
        Files.request("resolve", {
            "job": job.job,
            "action": action,
            "all": all
        });
        all = false;
    }

    function question() {
        const kind = job ? job.kind : "";
        if (kind === "move")
            return qsTrId("files.conflictSheet.inReplaceItWithThe");
        if (kind === "extract")
            return qsTrId("files.conflictSheet.inReplaceItWithTheOne");
        if (kind === "compress")
            return qsTrId("files.conflictSheet.inReplaceItWithTheOneYou");
        return qsTrId("files.conflictSheet.inReplaceItWithTheOneYouAre");
    }

    cardWidth: 460
    onDismissed: answer("skip")
    onAccepted: answer("replace")

    Text {
        width: parent.width
        text: sheet.target ? qsTrId("files.conflictSheet.alreadyExists").arg(sheet.target.name) : ""
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(16)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
        layer.enabled: sheet.veiled
        layer.effect: DemoBlur {}
    }
    Text {
        width: parent.width
        text: sheet.target ? sheet.question().arg(Files.tilde(sheet.target.parent)) : ""
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
        layer.enabled: sheet.veiled
        layer.effect: DemoBlur {}
    }

    Repeater {
        model: [
            {
                "title": qsTrId("files.conflictSheet.existing"),
                "entry": sheet.target
            },
            {
                "title": qsTrId("files.conflictSheet.replaceWith"),
                "entry": sheet.source
            }
        ]

        ConflictCard {
            required property var modelData

            width: parent.width
            title: modelData.title
            entry: modelData.entry
        }
    }

    ConflictApplyAll {
        width: parent.width
        checked: sheet.all
        visible: sheet.job !== null && sheet.job.totalFiles > 1
        onToggled: sheet.all = !sheet.all
    }

    ConflictActions {
        width: parent.width
        onAnswered: action => sheet.answer(action)
    }
}
