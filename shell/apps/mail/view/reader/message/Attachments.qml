pragma ComponentBehavior: Bound

// A message's attachments as chips: kind glyph, name and size; a click opens it, the download button saves it to Downloads.
import QtQuick
import qs.apps.mail
import qs.services.state
import qs.ui
import qs.ui.motion
import "../../mail-format.js" as F
import "../../kit/glyphs.js" as G
import "../../../../../services/i18n/fill.js" as Fill

Flow {
    id: flow

    required property var message
    readonly property var files: (message.attachments || []).filter(a => !a.inline)

    // A line for the view's toast.
    signal noticed(string text)

    function glyphOf(a) {
        const mime = a.mime || "";
        if (mime === "application/pdf")
            return G.pdf;
        return mime.startsWith("image/") ? G.image : G.file;
    }

    function save(a) {
        MailStore.saveAttachment(flow.message.id, a.index, (ok, result) => flow.noticed(ok ? qsTrId("mail.attachments.savedToDownloads").arg(String(result).split("/").pop()) : Fill.fill(qsTrId("mail.attachments.couldntSave"), [a.name, result])));
    }

    spacing: 8
    property bool active: true

    visible: active && files.length > 0

    Repeater {
        model: flow.files

        Rectangle {
            id: chip

            required property var modelData

            width: Math.min(260, row.implicitWidth + 8)
            height: 40
            radius: 12
            color: openMouse.containsMouse ? Theme.fillHover : Theme.fill

            Accessible.role: Accessible.Button
            Accessible.name: qsTrId("mail.attachments.open").arg(chip.modelData.name)

            MotionArea {
                id: openMouse

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: MailStore.openAttachment(flow.message.id, chip.modelData.index)
            }

            Row {
                id: row

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    text: flow.glyphOf(chip.modelData)
                    size: 18
                    color: Theme.inkDim
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 160)

                    Text {
                        width: Math.min(implicitWidth, 160)
                        text: chip.modelData.name
                        textFormat: Text.PlainText
                        elide: Text.ElideMiddle
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12.5)
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                    Text {
                        text: F.size(chip.modelData.size)
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }
                CircleButton {
                    anchors.verticalCenter: parent.verticalCenter
                    diameter: 28
                    dim: true
                    glyph: G.download
                    glyphSize: 15
                    label: qsTrId("mail.attachments.saveToDownloads").arg(chip.modelData.name)
                    onClicked: flow.save(chip.modelData)
                }
            }
        }
    }
}
