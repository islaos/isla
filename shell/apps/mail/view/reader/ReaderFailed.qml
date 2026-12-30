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
    title: qsTr("Couldn't open this conversation")
    text: qsTr("It may have moved, or Gmail didn't answer.")
    action: qsTr("Try again")
    onActivated: {
        const id = root.mail.openId;
        root.mail.openId = "";
        root.mail.open(id);
    }
}
