// The hero's top row: the calendar chip (and Read only), then edit, delete, more and close.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.kit.chip
import qs.services.state
import qs.ui
import "../lib/detail-text.js" as Copy
import "../../compose/glyphs.js" as G

Item {
    id: bar

    required property var view
    required property var event
    required property bool readOnly
    required property bool ics

    signal more(Item anchor)

    height: 28

    Row {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - acts.width - 6
        spacing: 6
        clip: true

        Chip {
            size: 26
            clickable: false
            face: Theme.mix(Theme.sheet, Qt.color(bar.event.color || Theme.accent), 0.12)
            glyph: bar.event.accountGlyph || ""
            glyphColor: Theme.inkDim
            dot: bar.event.color
            text: Copy.calLabel(bar.event)
        }
        Chip {
            visible: bar.readOnly
            size: 26
            clickable: false
            outline: true
            glyph: bar.ics ? G.rss : G.lock
            text: bar.ics ? qsTrId("calendar.heroActions.readOnlyIcs") : qsTrId("calendar.heroActions.readOnly")
        }
    }
    Row {
        id: acts

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        CircleButton {
            visible: !bar.readOnly
            diameter: 28
            dim: true
            glyph: G.pencil
            glyphSize: 15
            label: qsTrId("calendar.heroActions.editE")
            onClicked: bar.view.edit()
        }
        CircleButton {
            visible: !bar.readOnly
            diameter: 28
            dim: true
            glyph: G.trash
            glyphSize: 15
            label: qsTrId("calendar.heroActions.deleteDel")
            onClicked: bar.view.remove()
        }
        CircleButton {
            id: moreButton

            diameter: 28
            dim: true
            glyph: G.dots
            glyphSize: 15
            label: qsTrId("calendar.heroActions.moreActions")
            onClicked: bar.more(moreButton)
        }
        CircleButton {
            visible: bar.view.mode !== "agenda" && !bar.view.searching
            diameter: 28
            dim: true
            glyph: G.close
            glyphSize: 15
            label: qsTrId("calendar.heroActions.closeEsc")
            onClicked: bar.view.closePane()
        }
    }
}
