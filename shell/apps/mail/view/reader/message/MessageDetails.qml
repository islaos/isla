pragma ComponentBehavior: Bound

// A message's full From, To, Cc and Date, as a two column grid.
import QtQuick
import qs.services.state
import "../../mail-format.js" as F

Grid {
    id: grid

    required property var message
    required property date now

    columns: 2
    columnSpacing: 10
    rowSpacing: 3
    topPadding: 4

    Repeater {
        model: [[qsTrId("mail.messageDetails.from"), F.full(grid.message.from)], [qsTrId("mail.messageDetails.to"), (grid.message.to || []).map(F.full).join(", ")], [qsTrId("mail.messageDetails.cc"), (grid.message.cc || []).map(F.full).join(", ")], [qsTrId("mail.messageDetails.date"), F.messageDate(grid.message.date, grid.now)]].filter(r => r[1] !== "").reduce((a, r) => a.concat(r), [])

        Text {
            id: cell

            required property string modelData
            required property int index

            width: cell.index % 2 ? grid.width - 50 : 40
            text: cell.modelData
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: cell.index % 2 ? Theme.ink : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
