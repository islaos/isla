// The people line of an open Agenda row: the attendees' faces and how many accepted or have not replied.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui
import "../../../widgets/people/people.js" as People

Item {
    id: root

    property var event
    readonly property int confirmed: People.count(event, "accepted")
    readonly property int waiting: People.count(event, "needsAction")

    visible: People.others(event).length > 0
    implicitHeight: Math.max(18, faces.implicitHeight, count.implicitHeight)

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Faces {
            id: faces

            anchors.verticalCenter: parent.verticalCenter
            event: root.event
            max: 4
            size: 22
        }
        CalText {
            id: count

            anchors.verticalCenter: parent.verticalCenter
            size: 12.5
            color: Theme.inkDim
            textFormat: Text.StyledText
            text: qsTrId("glances.peekPeople.nAccepted", root.confirmed) + (root.waiting > 0 ? "<font color=\"" + Theme.inkFaint + "\"> · " + qsTrId("glances.peekPeople.nNoReply", root.waiting) + "</font>" : "") // i18n: not text
        }
    }
}
