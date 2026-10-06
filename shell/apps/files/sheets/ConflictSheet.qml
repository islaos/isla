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

    cardWidth: 460
    onDismissed: answer("skip")
    onAccepted: answer("replace")

    Text {
        width: parent.width
        text: sheet.target ? "\u201c" + sheet.target.name + "\u201d already exists" : ""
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
        text: sheet.target ? "in " + Files.tilde(sheet.target.parent) + ". Replace it with the one you are " + (({
                    "move": "moving",
                    "extract": "extracting",
                    "compress": "creating"
                })[sheet.job ? sheet.job.kind : ""] || "copying") + "?" : ""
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
                "title": "Existing",
                "entry": sheet.target
            },
            {
                "title": "Replace with",
                "entry": sheet.source
            }
        ]

        Rectangle {
            id: card

            required property var modelData

            width: parent.width
            height: 60
            radius: 14
            color: Theme.fill

            FileThumb {
                id: thumb

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                entry: card.modelData.entry
            }
            Column {
                anchors.left: thumb.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    text: card.modelData.title
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width
                    text: card.modelData.entry ? (card.modelData.entry.dir ? "Folder" : Files.formatSize(card.modelData.entry.size)) + ", modified " + Files.formatDate(card.modelData.entry.mtime) : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }
        }
    }

    // "Apply to all", only when more files may still clash.
    Item {
        width: parent.width
        height: 26
        visible: sheet.job !== null && sheet.job.totalFiles > 1

        Rectangle {
            id: box

            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 5
            color: sheet.all ? Theme.accent : "transparent"
            border.width: sheet.all ? 0 : 1.5
            border.color: Theme.inkDim

            Glyph {
                anchors.centerIn: parent
                visible: sheet.all
                text: FileIcons.check
                size: 13
                color: Theme.inkOnAccent
            }
        }
        Text {
            anchors.left: box.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "Do this for every conflict in this job"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: sheet.all = !sheet.all
        }
    }

    Item {
        width: parent.width
        height: 38

        DeskButton {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Cancel"
            quiet: true
            onClicked: sheet.answer("cancel")
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            DeskButton {
                text: "Skip"
                onClicked: sheet.answer("skip")
            }
            DeskButton {
                text: "Keep both"
                onClicked: sheet.answer("rename")
            }
            DeskButton {
                text: "Replace"
                primary: true
                onClicked: sheet.answer("replace")
            }
        }
    }
}
