// The form's title row (a calendar dot and the title field) and, once Save was tried with no title, the line that says so.
import QtQuick
import qs.apps.calendar.compose.form
import qs.services.state
import qs.ui

Column {
    id: row

    required property var form
    property color dot: Theme.accent
    readonly property bool missing: form.tried && title.text.trim() === ""
    readonly property var f: form.f
    property alias input: title

    spacing: 8

    FormRow {
        width: row.width
        height: Math.max(40, title.contentHeight + 12)
        dot: row.dot

        TextInput {
            id: title

            width: parent.width
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            text: row.f.title
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
            font.weight: Font.Bold
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: qsTrId("calendar.titleRow.title")
            onTextEdited: row.form.set("title", text)
            Keys.onPressed: event => row.form.handleKey(event)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: title.text === ""
                text: qsTrId("calendar.titleRow.title")
                font: title.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1.5
                color: row.missing ? Theme.danger : title.activeFocus ? Theme.accent : Theme.fillHover
            }
        }
    }
    Text {
        x: 38
        visible: row.missing
        height: visible ? implicitHeight : 0
        text: qsTrId("calendar.titleRow.giveTheEventATitle")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
    }
}
