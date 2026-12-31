pragma ComponentBehavior: Bound

// The open conversation's head: its subject, then its labels as small chips (Important first) and the message count.
import QtQuick
import qs.services.state

Column {
    id: head

    required property var thread
    property int count: 0
    readonly property var chips: (thread.important ? ["Important"] : []).concat(thread.labels || []) // i18n: not text

    spacing: 8

    Text {
        width: head.width
        text: head.thread.subject || qsTrId("mail.readerHead.noSubject")
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(19)
        font.weight: Font.Bold
        lineHeight: 1.15
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Flow {
        width: head.width
        spacing: 6
        visible: head.chips.length > 0 || head.count > 1

        Repeater {
            model: head.chips

            Rectangle {
                id: chip

                required property string modelData
                required property int index

                width: label.implicitWidth + 16
                height: 22
                radius: 11
                color: chip.modelData === "Important" && chip.index === 0 && head.thread.important ? Theme.attentionTint : Theme.fill // i18n: not text

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: chip.modelData === "Important" && chip.index === 0 && head.thread.important ? qsTrId("mail.readerHead.important") : chip.modelData // i18n: not text
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11.5)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
        }
        Text {
            height: 22
            verticalAlignment: Text.AlignVCenter
            visible: head.count > 1
            leftPadding: head.chips.length ? 4 : 0
            text: qsTrId("mail.readerHead.nMessages", head.count)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
}
