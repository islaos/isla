pragma ComponentBehavior: Bound
// The detail's attendees: "7 guests" with the answer counts, then the people in one column, or two when there are more than 3.
import QtQuick
import qs.services.state
import qs.ui
import "lib/detail-text.js" as Copy
import "../compose/glyphs.js" as G

Item {
    id: people

    required property var event
    readonly property var list: Copy.people(event)
    readonly property int columns: list.length > 3 ? 2 : 1

    implicitHeight: column.implicitHeight

    Column {
        id: column

        x: 4
        width: parent.width - 8
        spacing: 6

        Row {
            spacing: 8
            width: parent.width
            clip: true

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                text: G.people
                size: 16
                color: Theme.inkDim
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: people.list.length + (people.list.length === 1 ? " guest" : " guests")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Copy.counts(people.list)
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        Grid {
            id: grid

            x: 2
            width: parent.width - 2
            columns: people.columns
            columnSpacing: 10
            rowSpacing: 2

            Repeater {
                model: people.list

                PersonRow {
                    required property var modelData

                    width: (people.columns === 2 ? (grid.width - 10) / 2 : grid.width)
                    person: modelData
                }
            }
        }
    }
}
