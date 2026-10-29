pragma ComponentBehavior: Bound

// A permission prompt's body: the command, file or plan it asks about, the reason, and the provider's actions with their keys.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui.scroll

// The subject in a raised block (radius 16, mono 12 for a command, a
// path or a URL; a plan's text scrolls past 220 px), the reason (12.5
// dim), then the actions right-aligned, 8 apart, keyed 1, 2, 3 in order.
Column {
    id: body

    required property var prompt
    property bool busy: false

    signal answer(var args)

    // The n-th action (0-based), from its key.
    function pick(i) {
        if (!busy && i < prompt.actions.length)
            answer({
                actionId: prompt.actions[i].id
            });
    }

    spacing: 10

    Rectangle {
        width: body.width
        height: Math.min(subject.implicitHeight, body.prompt.kind === "plan" ? 220 : 120) + 20
        radius: 16
        color: Theme.raised
        visible: subject.text !== ""

        Flickable {
            anchors.fill: parent
            anchors.margins: 10
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            contentHeight: subject.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Label {
                id: subject

                width: parent.width
                wrapMode: body.prompt.kind === "plan" ? Text.Wrap : Text.WrapAnywhere
                textFormat: Text.PlainText
                size: body.prompt.kind === "plan" ? 13 : 12
                lineHeight: 1.25
                font.family: body.prompt.kind === "plan" ? Theme.font : Theme.mono
                color: Theme.ink
                text: body.prompt.kind === "plan" ? body.prompt.plan : body.prompt.kind === "command" ? "$ " + body.prompt.detail : body.prompt.detail
            }

            EdgeScroll {}
        }
    }

    Label {
        width: body.width
        leftPadding: 4
        rightPadding: 4
        visible: text !== ""
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        textFormat: Text.PlainText
        size: 12.5
        color: Theme.inkDim
        text: body.prompt.reason
    }

    Row {
        anchors.right: parent.right
        spacing: 8

        Repeater {
            model: body.prompt.actions

            delegate: ActionButton {
                required property var modelData
                required property int index

                text: modelData.label
                key: String(index + 1)
                variant: modelData.variant
                busy: body.busy
                onClicked: body.pick(index)
            }
        }
    }
}
