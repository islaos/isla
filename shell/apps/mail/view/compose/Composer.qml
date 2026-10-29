// The reply composer docked under the conversation: To, Cc and Bcc, the subject, a plain text body, Send (Ctrl+Enter) and Discard, sending and error lines.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Rectangle {
    id: composer

    // The view's MailState; its `draft` is edited in place.
    required property var mail
    readonly property var draft: mail.draft || ({})
    readonly property bool sending: mail.sending
    property bool copies: (draft.cc || []).length > 0 || (draft.bcc || []).length > 0
    readonly property var titles: ({
            reply: "Reply",
            replyAll: "Reply all",
            forward: "Forward"
        })
    readonly property bool ready: (draft.to || []).length + (draft.cc || []).length + (draft.bcc || []).length > 0

    function set(key, value) {
        const d = mail.draft;
        if (!d)
            return;
        d[key] = value;
        // A new object, so the bindings on the draft see the change.
        mail.draft = Object.assign({}, d);
    }

    function send() {
        if (!ready) {
            mail.sendError = "Add someone to send it to.";
            to.input.forceActiveFocus();
            return;
        }
        set("text", body.text);
        mail.send();
    }

    function focusFirst() {
        if (ready)
            body.focusText();
        else
            to.input.forceActiveFocus();
    }

    implicitHeight: column.implicitHeight + 24
    radius: 22
    color: Theme.raised
    border.width: 1
    border.color: Theme.border

    Component.onCompleted: Qt.callLater(focusFirst)

    Connections {
        target: composer.mail

        function onComposerFocusRequested() {
            composer.focusFirst();
        }
    }

    Column {
        id: column

        x: 14
        y: 12
        width: parent.width - 28
        spacing: 6

        Item {
            width: parent.width
            height: 26

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    text: composer.draft.mode === "forward" ? G.forward : composer.draft.mode === "replyAll" ? G.replyAll : G.reply
                    size: 15
                    color: Theme.inkDim
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: composer.titles[composer.draft.mode] || "Reply"
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }
            PillButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: !composer.copies
                small: true
                ghost: true
                text: "Cc and Bcc"
                onClicked: composer.copies = true
            }
        }

        RecipientField {
            id: to

            width: parent.width
            label: "To"
            people: composer.draft.to || []
            onChanged: people => composer.set("to", people)
            onSendWanted: composer.send()
        }
        RecipientField {
            width: parent.width
            visible: composer.copies
            label: "Cc"
            people: composer.draft.cc || []
            onChanged: people => composer.set("cc", people)
            onSendWanted: composer.send()
        }
        RecipientField {
            width: parent.width
            visible: composer.copies
            label: "Bcc"
            people: composer.draft.bcc || []
            onChanged: people => composer.set("bcc", people)
            onSendWanted: composer.send()
        }
        SubjectLine {
            width: parent.width
            text: composer.draft.subject || ""
            onEdited: text => composer.draft.subject = text
            onSendWanted: composer.send()
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Theme.line
        }
        BodyEditor {
            id: body

            width: parent.width
            text: composer.draft.text || ""
            onEdited: text => composer.draft.text = text
            onSendWanted: composer.send()
        }
        SendRow {
            width: parent.width
            sending: composer.sending
            error: composer.mail.sendError
            onSendWanted: composer.send()
            onDiscardWanted: composer.mail.discard()
        }
    }
}
