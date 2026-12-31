// The RSVP footer's head: "Going?" or "Your answer", the Yes/Maybe/No chips, and the more button.
import QtQuick
import qs.services.state
import qs.apps.calendar.compose.kit
import qs.ui
import "../../compose/glyphs.js" as G

Item {
    id: head

    required property var host

    // Too narrow for the label and the chips side by side (large text): chips go under it.
    readonly property bool stacked: question.implicitWidth + 6 + chips.width + (headMore.visible ? headMore.width + 6 : 0) > width

    visible: head.host.account !== null && head.host.account.state === "ok"
    width: parent.width
    height: stacked ? question.implicitHeight + 6 + chips.height : 36

    Text {
        id: question

        y: head.stacked ? 0 : (36 - height) / 2
        width: head.stacked ? parent.width - 34 : chips.x - 6
        text: head.host.ask ? qsTrId("calendar.rsvpHead.going") : qsTrId("calendar.rsvpHead.yourAnswer")
        elide: Text.ElideRight
        font.family: Theme.font
        font.pointSize: Theme.pt(13.5)
        font.weight: Font.Bold
        color: head.host.ask ? Theme.accent : Theme.ink
        renderType: Theme.textRendering
    }
    AnswerChips {
        id: chips

        x: head.stacked ? 0 : (headMore.visible ? headMore.x - 6 : head.width) - width
        y: head.stacked ? question.implicitHeight + 6 : 0
        response: head.host.event.response
        pending: head.host.pending
        onAnswer: response => head.host.answer(response)
    }
    CircleButton {
        id: headMore

        anchors.right: parent.right
        y: 4
        visible: !head.host.ask
        diameter: 28
        dim: true
        glyph: G.dots
        glyphSize: 15
        label: qsTrId("calendar.rsvpHead.moreReplyOptions")
        onClicked: head.host.menu(headMore)
    }
}
