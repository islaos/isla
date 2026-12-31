// The notifications widget's S form: the bell, how many wait, and "New".
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.state

TileStat {
    property int count: 0

    glyph: IslaState.dnd ? Theme.glyph.bellOff : Theme.glyph.bell
    value: String(count)
    title: qsTrId("panel.noteCount.new")
}
