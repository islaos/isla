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
        body.restart();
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
        event.accepted = body.pick(n);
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

            AskBody {
                id: body

                width: parent.width
                prompt: card.prompt
                agent: card.agent
                busy: card.busy
                onAnswer: args => card.send(args)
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

    AskReceipt {
        shown: card.shown && card.receipt !== null
        receipt: card.receipt
    }
}
