// A Google account's mark: the first letter of its label in a circle of the account's hue.
import QtQuick
import qs.apps.files
import qs.services.state

Rectangle {
    id: avatar

    property string label
    // The account's remote: its place among the accounts picks the hue (a
    // new one takes the next).
    property string remote: ""
    property real size: 22
    // Signed out: grey.
    property bool off: false
    readonly property int index: {
        const i = Files.drive.accounts.findIndex(p => p.device === avatar.remote);
        return i < 0 ? Files.drive.accounts.length : i;
    }
    readonly property color hue: [Theme.success, Theme.accent, Theme.warning, Theme.attention][index % 4]

    width: size
    height: size
    radius: size / 2
    color: off ? Theme.fill : Qt.alpha(hue, 0.22)

    Text {
        anchors.centerIn: parent
        text: avatar.label.trim().charAt(0).toUpperCase()
        font.family: Theme.font
        font.pixelSize: avatar.size * 0.58
        font.weight: Font.Bold
        color: avatar.off ? Theme.inkFaint : avatar.hue
        renderType: Theme.textRendering
    }
}
