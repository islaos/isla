pragma ComponentBehavior: Bound

// The call card's controls, spaced around: Microfone, Câmera, Compartilhar tela, Sair; or Recusar, Mensagem, Atender.
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.services.state

// Each control presses Slack's own button through SlackCalls.action.
// Mensagem declines and opens Slack, where the answer is typed. Once the
// call ended only Abrir no Slack is left.
Item {
    id: controls

    property bool ringing: false

    // Sair, Recusar or Atender: the card closes.
    signal ended

    readonly property var items: {
        if (ringing)
            return [
                {
                    id: "decline",
                    label: "Recusar",
                    glyph: LiveStyle.hangup,
                    tone: "danger"
                },
                {
                    id: "message",
                    label: "Mensagem",
                    glyph: LiveStyle.reply,
                    tone: ""
                },
                {
                    id: "join",
                    label: "Atender",
                    glyph: LiveStyle.phone,
                    tone: "accept"
                }
            ];
        if (Calls.state !== "live")
            return [
                {
                    id: "open",
                    label: "Abrir no Slack",
                    glyph: LiveStyle.openInNew,
                    tone: ""
                }
            ];
        return [
            {
                id: "mute",
                label: Calls.muted ? "Mudo" : "Microfone",
                glyph: Calls.muted ? LiveStyle.microphoneOff : LiveStyle.microphone,
                tone: Calls.muted ? "off" : ""
            },
            {
                id: "video",
                label: "Câmera",
                glyph: Calls.video ? LiveStyle.video : LiveStyle.videoOff,
                tone: Calls.video ? "on" : ""
            },
            {
                id: "share",
                label: Calls.sharing ? "Compartilhando" : "Compartilhar tela",
                glyph: LiveStyle.share,
                tone: Calls.sharing ? "on" : ""
            },
            {
                id: "leave",
                label: "Sair",
                glyph: LiveStyle.hangup,
                tone: "danger"
            }
        ];
    }

    function press(id: string) {
        if (id === "message") {
            SlackCalls.action("decline");
            IslaState.openSlack();
        } else if (id === "open") {
            IslaState.openSlack();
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
