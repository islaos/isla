// The pairing card's four sections, each revealed a little after the last: the head, the code or its field, the buttons and the foot.
import QtQuick
import qs.panel.hub
import qs.ui

// Layout, top to bottom (the concept's PairingCard: padding 24 20 20,
// sections 16 apart). `implicitHeight` is the card's.
Item {
    id: body

    required property bool shown
    required property var words
    property string code
    property bool keyboard: false
    property bool armed: false
    property bool canAccept: true
    property int buttonFocus: -1
    readonly property alias field: field
    readonly property alias foot: foot
    readonly property real middleY: 24 + head.implicitHeight + 16
    readonly property real middleHeight: words.code ? 48 : words.entry > 0 ? 40 : 0
    readonly property real buttonsY: middleY + (middleHeight > 0 ? middleHeight + 16 : 0)
    readonly property real footY: buttonsY + 36 + 16

    signal submitted
    signal declined
    signal accepted
    signal early
    signal leave(int dir)

    implicitHeight: footY + foot.implicitHeight + 20

    Reveal {
        x: 20
        y: 24
        width: body.width - 40
        height: head.implicitHeight
        shown: body.shown
        delay: 80
        fromScale: 0.96

        PairingHead {
            id: head

            width: parent.width
            title: body.words.title
            text: body.words.text
        }
    }

    Reveal {
        x: 20
        y: body.middleY
        width: body.width - 40
        height: body.middleHeight
        shown: body.shown && body.middleHeight > 0
        delay: 120
        fromScale: 0.96

        PairingCode {
            width: parent.width
            visible: body.words.code
            value: body.code
        }

        CodeField {
            id: field

            width: parent.width
            visible: body.words.entry > 0
            length: body.words.entry
            armed: body.armed
            placeholder: body.words.entry === 6 ? qsTrId("pairing.pairingBody.6Digits") : qsTrId("pairing.pairingBody.pin")
            onSubmitted: body.submitted()
            onEscaped: body.declined()
            onEarly: body.early()
            onLeave: dir => body.leave(dir)
        }
    }

    Reveal {
        x: 20
        y: body.buttonsY
        width: body.width - 40
        height: 36
        shown: body.shown
        delay: 160
        fromScale: 0.96

        PairingButtons {
            width: parent.width
            display: body.words.display
            acceptText: body.words.accept
            canAccept: body.canAccept
            focusIndex: body.buttonFocus
            onDeclined: body.declined()
            onAccepted: body.accepted()
        }
    }

    Reveal {
        x: 20
        y: body.footY
        width: body.width - 40
        height: foot.implicitHeight
        shown: body.shown
        delay: 200
        fromScale: 0.96

        PairingFoot {
            id: foot

            width: parent.width
            timeout: body.words.timeout
            keyboard: body.keyboard
        }
    }
}
