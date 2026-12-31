// The composer's subject line: a faint "Subject" label and a one-line input (prefilled Re: or Fwd:).
import QtQuick
import qs.services.state

Item {
    id: line

    property string text

    signal edited(string text)
    signal sendWanted

    implicitHeight: 32

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("mail.subjectLine.subject")
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    TextInput {
        x: 60
        width: parent.width - x
        anchors.verticalCenter: parent.verticalCenter
        text: line.text
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        Accessible.name: qsTrId("mail.subjectLine.subject")
        onTextEdited: line.edited(text)
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ControlModifier)) {
                event.accepted = true;
                line.sendWanted();
            }
        }
    }
}
