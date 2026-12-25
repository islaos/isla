// The call live glance: a Slack huddle at the front of the carousel (rank 30), its row, mini, card and quick actions.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state
import "../../services/i18n/emphasis.js" as Emphasis

// Available while a huddle runs and for its 2.6 s ended note; the rest
// target while it lives, never collapsed by the idle return (SPEC 2.4).
// Quick actions (SPEC 4.4, live Call): Mute microphone (keeps the card
// open), Leave call, Open in Slack.
GlanceDef {
    name: "call" // i18n: not text
    label: qsTr("Call")
    glyph: LiveStyle.phone
    liveRank: 30
    available: Calls.state !== ""
    row: Component {
        CallRow {}
    }
    mini: Component {
        CallMini {}
    }
    card: Component {
        CallCard {}
    }

    function menuHead(entry) {
        if (Calls.state !== "live")
            return Object.assign({
                glyph: LiveStyle.hangup
            }, Emphasis.split(qsTr("Call ended, *%1 min*"), [Calls.endedMin]));
        return {
            glyph: LiveStyle.inTalk,
            text: Calls.title + ", ",
            bold: Calls.elapsed
        };
    }

    function actions(entry) {
        const open = {
            label: qsTr("Open in %1").arg(Calls.appName),
            glyph: LiveStyle.openInNew,
            run: (deck, e) => IslaState.openWebApp("slack", deck.screenName)
        };
        if (Calls.state !== "live")
            return [open];
        return [
            {
                label: Calls.muted ? qsTr("Unmute microphone") : qsTr("Mute microphone"),
                glyph: Calls.muted ? LiveStyle.microphoneOff : LiveStyle.microphone,
                keep: true,
                on: Calls.muted,
                run: (deck, e) => SlackCalls.action("mute")
            },
            {
                label: qsTr("Leave call"),
                glyph: LiveStyle.hangup,
                run: (deck, e) => SlackCalls.action("leave")
            },
            open];
    }
}
