// The reader's failed state: the conversation would not open, with a retry.
import QtQuick
import qs.apps.mail.view.kit
import "../kit/glyphs.js" as G

EmptyState {
    id: root

    // The view's MailState.
    required property var mail

    warn: true
    glyph: G.alert
    title: qsTrId("mail.readerFailed.couldntOpenThisConversation")
    text: qsTrId("mail.readerFailed.itMayHaveMovedOr")
    action: qsTrId("mail.readerFailed.tryAgain")
    onActivated: {
        const id = root.mail.openId;
        root.mail.openId = "";
        root.mail.open(id);
    }
}
