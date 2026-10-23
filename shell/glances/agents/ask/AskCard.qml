pragma ComponentBehavior: Bound

// An agent's prompt answered in the pill: the head, the permission or question body, and the receipt once it is resolved.
import QtQuick
import qs.glances.agents.live
import qs.glances.kit
import qs.glances.parts
import qs.services.paseo
import qs.services.state
import qs.ui

// 430 wide, padding 14, radius 28, the height of its content. Keys 1 to
// 9 pick the matching choice (an action, or a question's option) unless
// the reply field has the keyboard; Enter sends only from that field,
// so no key allows anything by default; Esc closes the card and the
// prompt keeps waiting in the agents glance. Resolved (here or in
// Paseo), the card shrinks to the 220 x 40 receipt ("Allowed", "Denied
// in Paseo") and closes after 900 ms.
GlanceCard {
    id: card

    readonly property string requestId: entry && entry.data ? entry.data.requestId : ""
    property var prompt: null
    readonly property var agent: prompt ? Paseo.agent(prompt.agentId) : null
    readonly property var receipt: Agents.receiptOf(requestId)
    property bool busy: false
    property string failure: ""

    function take() {
        const p = Paseo.prompt(requestId);
        if (p)
            prompt = p;
    }

    // Another request in the same card (an ear clicked while it was
    // open): nothing of the last one carries over, the body included.
    // One that is no longer pending (a stale ear) closes the card.
    function reset() {
        prompt = Paseo.prompt(requestId);
        busy = false;
        failure = "";
        done.stop();
        body.active = false;
        body.active = Qt.binding(() => card.prompt !== null);
        if (!prompt && !receipt && requestId !== "")
            Qt.callLater(card.closeRequested);
    }

    function send(args) {
        if (busy || !prompt)
            return;
        const id = requestId;
        busy = true;
        failure = "";
        Paseo.respond(prompt, args, (ok, error) => {
            if (card.requestId !== id)
                return;
            card.busy = false;
            if (!ok)
                card.failure = error === "notFound" ? "Already answered" : "Not sent, try again";
        });
    }

    implicitWidth: receipt ? 220 : 430
    implicitHeight: receipt ? 40 : content.implicitHeight + 28
    radius: receipt ? 20 : 28

    onRequestIdChanged: reset()
    Component.onCompleted: reset()
    onShownChanged: if (shown)
        forceActiveFocus()
    onReceiptChanged: if (receipt)
        done.restart()
    Keys.onEscapePressed: card.closeRequested()
    Keys.onPressed: event => {
        const n = event.key - Qt.Key_1;
        if (n < 0 || n >= 9)
            return;
        const question = body.item as QuestionBody;
        const permission = body.item as PermissionBody;
        if (question)
            question.pick(n);
        else if (permission)
            permission.pick(n);
        event.accepted = question !== null || permission !== null;
    }

    Connections {
        target: Paseo

        function onAgentsChanged() {
            card.take();
        }
    }

    Timer {
        id: done

        interval: 900
        onTriggered: card.closeRequested()
    }

    Reveal {
        anchors.fill: parent
        shown: card.shown && !card.receipt
        delay: 60

        Column {
            id: content

            x: 14
            y: 14
            width: card.width - 28
            spacing: 12

            AskHead {
                width: parent.width
                prompt: card.prompt
                agent: card.agent
                back: card.fromPanel
                onFold: card.closeRequested()
            }

            Loader {
                id: body

                width: parent.width
                active: card.prompt !== null
                sourceComponent: card.prompt && card.prompt.kind === "question" ? question : permission
            }

            Label {
                visible: card.failure !== ""
                leftPadding: 4
                size: 12.5
                color: Theme.danger
                text: card.failure
            }
        }
    }

    Component {
        id: permission

        PermissionBody {
            prompt: card.prompt
            busy: card.busy
            onAnswer: args => card.send(args)
        }
    }

    Component {
        id: question

        QuestionBody {
            prompt: card.prompt
            provider: card.agent ? card.agent.providerLabel : "the agent"
            busy: card.busy
            onAnswer: args => card.send(args)
        }
    }

    Reveal {
        anchors.fill: parent
        shown: card.shown && card.receipt !== null
        delay: 80

        Row {
            anchors.centerIn: parent
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: card.receipt && card.receipt.outcome === "denied" ? Theme.attention : Theme.success
                text: card.receipt && card.receipt.outcome === "denied" ? Theme.glyph.close : Theme.glyph.check
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                bold: true
                text: card.receipt ? card.receipt.text : ""
            }
        }
    }
}
