// An overlap line of an open Agenda row: "Overlaps 2:30 PM <title> <account>", in the danger tone.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui
import "../../../widgets/fmt.js" as Fmt

// Only the title elides. `modelData` is the conflicting event.
Item {
    id: clash

    required property var modelData

    implicitHeight: Math.max(18, at.implicitHeight)

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            width: 14
            size: 14
            color: Theme.danger
            text: CalGlyph.calAlert
        }
        CalText {
            id: at

            size: 12.5
            color: Theme.inkDim
            text: qsTrId("glances.peekConflict.overlaps").arg(Fmt.hm(clash.modelData.start))
        }
        CalText {
            width: Math.max(0, Math.min(implicitWidth, clash.width - 14 - at.implicitWidth - who.implicitWidth - 14 - 32))
            size: 12.5
            bold: true
            elide: Text.ElideRight
            text: Fmt.short(clash.modelData.title)
        }
        CalText {
            id: who

            size: 12.5
            color: Theme.inkDim
            text: clash.modelData.accountLabel || ""
        }
        AccountMark {
            width: 14
            event: clash.modelData
            force: true
        }
    }
}
