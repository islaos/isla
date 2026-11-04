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
            title: "Copy"
            body: "Adds new and changed files. Nothing in Drive is ever removed, even after you delete it here."
            selected: modes.mode === "copy"
            onClicked: modes.chosen("copy")
        }
        ModeCard {
            id: mirrorCard

            width: modes.cardWidth
            height: modes.cardHeight
            title: "Mirror"
            body: "Drive keeps exactly what is in " + modes.name + ". Files you delete here are removed from Drive too."
            selected: modes.mode === "mirror"
            onClicked: modes.chosen("mirror")
        }
        ModeCard {
            id: packedCard

            width: modes.cardWidth
            height: modes.cardHeight
            title: "Packed"
            body: "Best for folders with many small files. Fast to back up; in Drive it is one encrypted archive, so browse and restore it here in Isla."
            hint: "Needs a repository password (modules.isla.drive.resticPasswordFile)"
            available: Files.drive.packedAvailable
            selected: modes.mode === "packed"
            onClicked: modes.chosen("packed")
        }
    }

    Text {
        visible: modes.mode === "packed"
        text: "Kept: last 7 days, 4 weeks, 12 months"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
