// The ringing call's temporary glance ("ring"): its 64 px row, the call card in its ringing state and the answers.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state
import "../../services/i18n/emphasis.js" as Emphasis

// Never a carousel glance of its own (available false): Calls hands
// decks the temporary entry { key: "ring", id: "ring" } or an ear while
// a huddle invite rings, and drops it when the invite goes. It never
// leaves by time and never bubbles. Quick actions (SPEC 4.4, ringing
// Call): Answer, Decline, Reply with a message (declines and opens
// Slack, where the message is typed).
GlanceDef {
    name: "ring" // i18n: not text
    label: qsTrId("glances.ringGlance.call")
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
        const sentence = Calls.inviteChannel !== "" ? qsTrId("glances.ringGlance.huddleIn") : qsTrId("glances.ringGlance.huddleInSlack");
        return Object.assign({
            glyph: LiveStyle.inTalk
        }, Emphasis.split(sentence, [Calls.caller, Calls.inviteChannel]));
    }

    function actions(entry) {
        return [
            {
                label: qsTrId("glances.ringGlance.answer"),
                glyph: LiveStyle.phone,
                run: (deck, e) => SlackCalls.action("join")
            },
            {
                label: qsTrId("glances.ringGlance.decline"),
                glyph: LiveStyle.hangup,
                run: (deck, e) => SlackCalls.action("decline")
            },
            {
                label: qsTrId("glances.ringGlance.replyWithAMessage"),
                glyph: LiveStyle.reply,
                run: (deck, e) => {
                    SlackCalls.action("decline");
                    IslaState.openWebApp("slack", deck.screenName);
                }
            }
        ];
    }
}
