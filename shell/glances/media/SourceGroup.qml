pragma ComponentBehavior: Bound

// The Media card's list of everything that plays when it is more than one thing: a click goes to that tab or app.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.system.media.sources

Group {
    id: group

    // One was picked and is on its way to the front.
    signal opened

    Caption {
        text: qsTrId("glances.sourceGroup.playingNow")
    }

    Repeater {
        model: MediaSources.playing

        ListRow {
            required property var modelData

            compact: true
            glyph: modelData.kind === "tab" ? Theme.glyph.web : Theme.glyph.music
            glyphColor: Theme.inkDim
            title: MediaSources.titleOf(modelData)
            sub: modelData.from
            trail: Theme.glyph.chevronRight
            onClicked: if (MediaSources.open(modelData))
                group.opened()
        }
    }
}
