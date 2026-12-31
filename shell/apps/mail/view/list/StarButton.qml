// A conversation's star: filled when starred, outline otherwise; a click toggles it.
import QtQuick
import qs.apps.mail
import qs.ui
import "../kit/glyphs.js" as G

CircleButton {
    id: root

    property var thread: ({})
    readonly property bool starred: !!thread.starred

    diameter: 28
    dim: !starred
    lit: starred
    glyph: starred ? G.star : G.starOutline
    glyphSize: 15
    label: starred ? qsTrId("mail.starButton.removeStar") : qsTrId("mail.starButton.addStar")
    onClicked: MailStore.act(root.starred ? "unstar" : "star", [root.thread.id])
}
