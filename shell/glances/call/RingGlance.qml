// The ringing call's temporary glance ("ring"): its 64 px row, the call card in its ringing state and the answers.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state

// Never a carousel glance of its own (available false): Calls hands
// decks the temporary entry { key: "ring", id: "ring" } or an ear while
// a huddle invite rings, and drops it when the invite goes. It never
// leaves by time and never bubbles. Quick actions (SPEC 4.4, Chamada
// tocando): Atender, Recusar, Responder com mensagem (declines and opens
// Slack, where the message is typed).
GlanceDef {
    name: "ring"
    label: "Chamada"
    glyph: LiveStyle.phone
    bubbleable: false
    hideable: false
    available: false
    busyGuard: true
    row: Component {
        RingRow {}
    }
    card: Component {
        CallCard {}
    }

    function menuHead(entry) {
        return {
            glyph: LiveStyle.inTalk,
            text: "",
            bold: Calls.caller,
            tail: ", " + Calls.inviteWhere.toLowerCase()
        };
    }

    function actions(entry) {
        return [
            {
                label: "Atender",
                glyph: LiveStyle.phone,
                run: (deck, e) => SlackCalls.action("join")
            },
            {
                label: "Recusar",
                glyph: LiveStyle.hangup,
                run: (deck, e) => SlackCalls.action("decline")
            },
            {
                label: "Responder com mensagem",
                glyph: LiveStyle.reply,
                run: (deck, e) => {
                    SlackCalls.action("decline");
                    IslaState.openSlack(deck.screenName);
                }
            }
        ];
    }
}
