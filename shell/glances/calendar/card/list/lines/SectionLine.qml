// The Agenda list's section line: its title on the left, its note on the right.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import "../../../widgets/fmt.js" as Fmt

// Padding 6 10 4, 12 px, title bold ink dim, note faint on the right.
Item {
    id: root

    property var line: ({})

    // Padding 6 10 4 around a 12 px line box (14, scaled with the text).
    implicitHeight: 10 + Theme.fs(14)

    CalText {
        id: title

        x: 10
        y: 6
        size: 12
        bold: true
        color: Theme.inkDim
        text: root.line.day === "today" ? qsTrId("glances.sectionLine.today") : qsTrId("glances.sectionLine.tomorrow")
    }
    CalText {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.baseline: title.baseline
        size: 12
        color: Theme.inkFaint
        text: {
            if (root.line.day === "tomorrow")
                return root.line.date ? Fmt.weekday(root.line.date) : "";
            return root.line.count < 0 ? qsTrId("glances.sectionLine.loading") : qsTrId("glances.sectionLine.nEventS", root.line.count ?? 0);
        }
    }
}
