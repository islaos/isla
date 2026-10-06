pragma ComponentBehavior: Bound

// A list of notifications on the notifications screen: NoticeRows 4 apart, or a quiet line when empty.
import QtQuick
import qs.services.state
import qs.ui

// Passes the row signals up with the notification they are about.
// `empty` (e.g. "Tudo lido") shows a 52 px line with the check when the
// model is empty; without it an empty list takes no room.
Column {
    id: list

    property var model: []
    property var now: new Date()
    property var replying: null
    property bool faded: false
    property string empty: ""

    signal openRequested(var n)
    signal replyRequested(var n)
    signal replyClosed(var n)

    spacing: 4

    Repeater {
        model: list.model

        delegate: NoticeRow {
            required property var modelData

            width: list.width
            n: modelData
            now: list.now
            faded: list.faded
            replying: list.replying === modelData
            onOpenRequested: list.openRequested(modelData)
            onReplyRequested: list.replyRequested(modelData)
            onReplyClosed: list.replyClosed(modelData)
        }
    }

    Item {
        width: list.width
        height: 52
        visible: list.model.length === 0 && list.empty !== ""

        Row {
            anchors.centerIn: parent
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 17
                // nf-md-check_all
                text: String.fromCodePoint(0xF012D)
                color: Theme.accent
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: list.empty
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
