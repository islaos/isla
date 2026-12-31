// The Features map's foot: the selected feature's glyph, name, one line and keys, then the keys that drive the map.
import QtQuick
import qs.services.guide
import qs.services.state
import qs.switcher
import qs.ui
import "../services/guide/features.js" as Registry

// 56 high, radius 22, `raised`, padding 0 16; the glyph 20 in a 24 slot,
// the name 13 bold over the line 12 dim; a hairline before "Enter opens,
// Esc closes" (an entry no list opens says how it shows instead).
Rectangle {
    id: foot

    readonly property var entry: Registry.byId(Guide.selected, IslaState.featureView)
    readonly property var caps: entry ? Registry.keycaps(entry) : []

    height: 56
    radius: 22
    color: Theme.raised

    Glyph {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: Theme.inkDim
        text: foot.entry ? Theme.glyph[foot.entry.glyph] ?? "" : Theme.glyph.search
    }

    Column {
        x: 52
        width: trail.x - 16 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: foot.entry ? Registry.text(foot.entry.name) : qsTrId("guide.guideFoot.nothingToOpen")
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: foot.entry ? Registry.text(foot.entry.line) : qsTrId("guide.guideFoot.tryOtherWords")
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    GuideFootKeys {
        id: trail

        x: foot.width - width - 16
        anchors.verticalCenter: parent.verticalCenter
        entry: foot.entry
        caps: foot.caps
    }
}
