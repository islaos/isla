pragma ComponentBehavior: Bound
// The detail's facts under a line: the reminder and "In the Work account · you@work.example".
import QtQuick
import "../../../services/i18n/fill.js" as Fill
import qs.services.state
import qs.ui
import "lib/detail-text.js" as Copy
import "../compose/glyphs.js" as G

Item {
    id: facts

    required property var event

    implicitHeight: column.implicitHeight + 8

    Rectangle {
        x: 4
        width: parent.width - 8
        height: 1
        color: Theme.line
    }
    Column {
        id: column

        x: 4
        y: 8
        width: parent.width - 8
        spacing: 4

        Repeater {
            model: [
                {
                    "glyph": G.bell,
                    "text": Copy.reminders(facts.event)
                },
                {
                    "glyph": facts.event.accountGlyph || "",
                    "text": Fill.fill(qsTrId("calendar.facts.inTheAccount"), [facts.event.accountLabel, facts.event.account])
                }
            ]

            Row {
                id: fact

                required property var modelData

                width: column.width
                spacing: 10

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    text: fact.modelData.glyph
                    size: 14
                    color: Theme.inkFaint
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28
                    text: fact.modelData.text
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
