// The ways a backup keeps a folder in Drive (Copy, Mirror, Packed) side by side, and what Packed keeps.
import QtQuick
import qs.apps.files
import qs.services.state

// Three cards of one height; Packed is off while the core has no
// repository password (Files.drive.packedAvailable).
Column {
    id: modes

    property string mode: "copy"
    // The folder's name, for Mirror's words.
    property string name: ""
    readonly property real cardWidth: (width - 20) / 3
    readonly property real cardHeight: Math.max(copyCard.implicitHeight, mirrorCard.implicitHeight, packedCard.implicitHeight)

    signal chosen(string mode)

    spacing: 8

    Row {
        spacing: 10

        ModeCard {
            id: copyCard

            width: modes.cardWidth
            height: modes.cardHeight
            title: qsTrId("files.modeRow.copy")
            body: qsTrId("files.modeRow.addsNewAndChangedFiles")
            selected: modes.mode === "copy"
            onClicked: modes.chosen("copy")
        }
        ModeCard {
            id: mirrorCard

            width: modes.cardWidth
            height: modes.cardHeight
            title: qsTrId("files.modeRow.mirror")
            body: qsTrId("files.modeRow.driveKeepsExactlyWhatIs").arg(modes.name)
            selected: modes.mode === "mirror"
            onClicked: modes.chosen("mirror")
        }
        ModeCard {
            id: packedCard

            width: modes.cardWidth
            height: modes.cardHeight
            title: qsTrId("files.modeRow.packed")
            body: qsTrId("files.modeRow.bestForFoldersWithMany")
            hint: qsTrId("files.modeRow.needsARepositoryPasswordModules")
            available: Files.drive.packedAvailable
            selected: modes.mode === "packed"
            onClicked: modes.chosen("packed")
        }
    }

    Text {
        visible: modes.mode === "packed"
        text: qsTrId("files.modeRow.keptLast7Days4")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
