// A sender's face for a history row: their picture, else initials on a tint picked from the name.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

// The mock's kit Avatar (circle, `size` 32): the notification's own picture
// when it came with one, else the first letters of the summary (the
// sender's name) on one of five theme tints chosen by a stable hash of it,
// so the same sender keeps the same colour.
Item {
    id: avatar

    // The notification (Quickshell Notification) it stands for.
    required property var note
    property real size: 32

    readonly property string sender: NotificationCenter.summaryOf(note)
    readonly property bool picture: NoticePicture.hasPicture(note)
    readonly property var tints: [[Theme.accentTint, Theme.accent], [Theme.successTint, Theme.success], [Theme.warningTint, Theme.warning], [Theme.attentionTint, Theme.attention], [Theme.dangerTint, Theme.danger]]
    readonly property var tone: tints[hash(sender) % tints.length]

    implicitWidth: size
    implicitHeight: size

    function hash(text) {
        let h = 0;
        for (const ch of text)
            h = (h * 31 + ch.codePointAt(0)) >>> 0;
        return h;
    }

    function initials(text) {
        const words = text.trim().split(/\s+/).filter(w => w !== "");
        const lead = w => String.fromCodePoint(w.codePointAt(0));
        const first = words.length > 0 ? lead(words[0]) : "";
        const last = words.length > 1 ? lead(words[words.length - 1]) : "";
        return String(first + last).toUpperCase();
    }

    Accessible.role: Accessible.Graphic
    Accessible.name: sender

    Artwork {
        anchors.fill: parent
        visible: avatar.picture
        size: avatar.size
        radius: avatar.size / 2
        icon: false
        fallback: Theme.glyph.bell
        source: avatar.picture ? NoticePicture.iconFor(avatar.note) : ""
    }

    Rectangle {
        anchors.fill: parent
        visible: !avatar.picture
        radius: avatar.size / 2
        color: avatar.tone[0]

        Text {
            anchors.centerIn: parent
            text: avatar.initials(avatar.sender)
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(avatar.size * 0.38))
            font.weight: Font.Bold
            color: avatar.tone[1]
            renderType: Theme.textRendering
        }
    }
}
