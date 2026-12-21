// A person's face on the greeter: their initials on a theme tint chosen from the name, so the same account keeps the same colour.
import QtQuick
import qs.services.state

// The mock's kit Avatar (circle, 36 px): the accent, success, warning,
// attention or danger tint by a stable hash of the name, the initials in
// that colour (first and last word).
Item {
    id: face

    property string name: ""
    property real size: 36

    readonly property var tints: [[Theme.accentTint, Theme.accent], [Theme.successTint, Theme.success], [Theme.warningTint, Theme.warning], [Theme.attentionTint, Theme.attention], [Theme.dangerTint, Theme.danger]]
    readonly property var tone: tints[hash(name) % tints.length]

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

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        radius: face.size / 2
        color: face.tone[0]

        Text {
            anchors.centerIn: parent
            text: face.initials(face.name)
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(face.size * 0.38))
            font.weight: Font.Bold
            color: face.tone[1]
            renderType: Theme.textRendering
        }
    }
}
