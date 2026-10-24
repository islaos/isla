// The notifications screen's question before Clear history: "Clear all 5? Pending ones go too." with Cancel and the danger Clear history, on the danger tint.
import QtQuick
import qs.control.parts
import qs.services.state

// HANDOFF "Slice 15", notifications: padding 8 8 8 16, radius 22,
// `dangerTint` over `raised`; the question 13 px wraps beside the buttons
// (Cancel quiet, Clear history destructive).
Rectangle {
    id: bar

    property int count: 0
    property bool pending: false

    signal cancelled
    signal confirmed

    implicitHeight: Math.max(52, question.implicitHeight + 16)
    radius: 22
    color: Theme.over(Theme.dangerTint, Theme.raised)

    Accessible.role: Accessible.AlertMessage
    Accessible.name: question.text

    Text {
        id: question

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: buttons.x - 12 - x
        wrapMode: Text.WordWrap
        text: "Clear all " + bar.count + "?" + (bar.pending ? " Pending ones go too." : "")
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Row {
        id: buttons

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        PillButton {
            text: "Cancel"
            onClicked: bar.cancelled()
        }
        PillButton {
            danger: true
            text: "Clear history"
            onClicked: bar.confirmed()
        }
    }
}
