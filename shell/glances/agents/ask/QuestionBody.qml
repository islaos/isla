pragma ComponentBehavior: Bound

// A question prompt's body: the question, one row per option with its key, and the reply field; several questions one after another.
import QtQuick
import qs.glances.agents.parts
import qs.glances.parts
import qs.services.state

// Questions go one at a time ("Question 1 of 3" over the text when
// there are several). A single-choice option answers it at once (click
// or its key); a multiple-choice one toggles, and the reply pill's send
// takes the picks. Typing is open only where the question takes a typed
// answer; text there replaces a single choice and joins multiple ones,
// and an optional comment may go empty, the way Paseo's app answers.
// The last answer sends every answer, keyed by each question's header.
Column {
    id: body

    required property var prompt
    property string provider: "the agent"
    property bool busy: false
    property int index: 0
    property var picked: []
    property var answers: ({})
    readonly property var question: prompt.questions.length > index ? prompt.questions[index] : null
    // An optional comment: no options, and an empty answer is fine.
    readonly property bool optional: question !== null && question.empty && question.options.length === 0

    signal answer(var args)

    // The answer to the question on screen, then the next one or the end.
    function settle(value) {
        const next = Object.assign({}, answers, {
            [question.header]: value
        });
        if (index + 1 < prompt.questions.length) {
            answers = next;
            picked = [];
            reply.clear();
            index++;
        } else {
            answer({
                answers: next
            });
        }
    }

    // The n-th option (0-based), from its key or a click.
    function pick(i) {
        if (busy || !question || i >= question.options.length)
            return;
        if (!question.multi)
            return settle(question.options[i].label);
        picked = picked.includes(i) ? picked.filter(x => x !== i) : picked.concat([i]).sort();
    }

    // From the reply pill: typed text (only where the question takes it),
    // the picks, or "" for an optional comment left empty, as Paseo's
    // app sends it.
    function submit(text) {
        const labels = picked.map(i => question.options[i].label);
        if (text !== "" && question.other)
            settle(question.multi ? labels.concat([text]).join(", ") : text);
        else if (labels.length > 0)
            settle(labels.join(", "));
        else if (optional)
            settle("");
    }

    spacing: 8

    Label {
        visible: body.prompt.questions.length > 1
        leftPadding: 4
        size: 12
        color: Theme.inkFaint
        text: "Question " + (body.index + 1) + " of " + body.prompt.questions.length
    }

    Label {
        width: body.width
        leftPadding: 4
        rightPadding: 4
        bottomPadding: 2
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        lineHeight: 1.2
        text: body.question ? body.question.text : ""
    }

    Repeater {
        model: body.question ? body.question.options : []

        delegate: Rectangle {
            id: option

            required property var modelData
            required property int index
            readonly property bool on: body.picked.includes(index)

            width: body.width
            height: Math.max(40, words.implicitHeight + 16)
            radius: 14
            color: on ? Theme.accentTint : hover.containsMouse ? Theme.raisedHigh : Theme.raised

            KeyHint {
                id: hint

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                key: String(option.index + 1)
            }

            Column {
                id: words

                x: hint.x + hint.width + 10
                width: option.width - x - 12
                anchors.verticalCenter: parent.verticalCenter

                Label {
                    width: parent.width
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    bold: option.on
                    text: option.modelData.label
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                    size: 12
                    color: Theme.inkDim
                    text: option.modelData.description
                }
            }

            MouseArea {
                id: hover

                anchors.fill: parent
                hoverEnabled: true
                enabled: !body.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: body.pick(option.index)
            }
        }
    }

    ReplyBox {
        id: reply

        width: body.width
        visible: body.question !== null && (body.question.other || body.question.multi)
        typing: body.question !== null && body.question.other
        placeholder: typing ? "Reply to " + body.provider : "Send"
        canSend: body.picked.length > 0 || body.optional
        busy: body.busy
        onSubmitted: text => body.submit(text)
    }
}
