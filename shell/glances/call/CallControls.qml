pragma ComponentBehavior: Bound

// The call card's controls, spaced around: Microphone, Camera, Share screen, Leave; or Decline, Message, Answer.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.services.state

// Each control presses Slack's own button through SlackCalls.action.
// Message declines and opens Slack, where the answer is typed. Once the
// call ended only Open in Slack is left.
Item {
    id: controls

    property bool ringing: false

    // Leave, Decline or Answer: the card closes.
    signal ended

    readonly property var items: {
        if (ringing)
            return [
                {
                    id: "decline",
                    label: qsTrId("glances.callControls.decline"),
                    glyph: LiveStyle.hangup,
                    tone: "danger"
                },
                {
                    id: "message",
                    label: qsTrId("glances.callControls.message"),
                    glyph: LiveStyle.reply,
                    tone: ""
                },
                {
                    id: "join",
                    label: qsTrId("glances.callControls.answer"),
                    glyph: LiveStyle.phone,
                    tone: "accept"
                }
            ];
        if (Calls.state !== "live")
            return [
                {
                    id: "open",
                    label: qsTrId("glances.callControls.openInSlack"),
                    glyph: LiveStyle.openInNew,
                    tone: ""
                }
            ];
        return [
            {
                id: "mute",
                label: Calls.muted ? qsTrId("glances.callControls.muted") : qsTrId("glances.callControls.microphone"),
                glyph: Calls.muted ? LiveStyle.microphoneOff : LiveStyle.microphone,
                tone: Calls.muted ? "off" : ""
            },
            {
                id: "video",
                label: qsTrId("glances.callControls.camera"),
                glyph: Calls.video ? LiveStyle.video : LiveStyle.videoOff,
                tone: Calls.video ? "on" : ""
            },
            {
                id: "share",
                label: Calls.sharing ? qsTrId("glances.callControls.sharing") : qsTrId("glances.callControls.shareScreen"),
                glyph: LiveStyle.share,
                tone: Calls.sharing ? "on" : ""
            },
            {
                id: "leave",
                label: qsTrId("glances.callControls.leave"),
                glyph: LiveStyle.hangup,
                tone: "danger"
            }
        ];
    }

    function press(id: string) {
        if (id === "message") {
            SlackCalls.action("decline");
            IslaState.openWebApp("slack");
        } else if (id === "open") {
            IslaState.openWebApp("slack");
        } else {
            SlackCalls.action(id);
        }
        if (["leave", "decline", "join", "message", "open"].includes(id))
            ended();
    }

    // The button, the gap and the caption's 17 px line box (mock 12 px).
    implicitHeight: 52 + 6 + 17

    Repeater {
        model: controls.items

        delegate: CallControl {
            required property var modelData
            required property int index

            x: Math.round((index + 0.5) * controls.width / controls.items.length - width / 2)
            glyph: modelData.glyph
            label: modelData.label
            tone: modelData.tone
            onClicked: controls.press(modelData.id)
        }
    }
}
