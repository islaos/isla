// The leading mark of a place row: its glyph, or an account's letter avatar.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.services.state
import qs.ui

// The glyph (16 px) of a place, tinted by its state, or the avatar of a
// Google account (`cloud`; `off` while it is signed out). The row anchors the
// name to this item's right edge.
Item {
    id: mark

    required property var place
    property bool cloud: false
    property bool connect: false
    property bool current: false
    property bool dropHot: false
    property bool dimmed: false
    property bool signedOut: false

    x: 10
    width: 16
    height: parent.height

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        visible: !mark.cloud
        text: mark.connect ? FileIcons.plus : FileIcons.place(mark.place.icon)
        size: 16
        color: mark.dropHot ? Theme.inkOnAccent : (mark.dimmed ? Theme.inkFaint : (mark.connect || mark.current ? Theme.accent : Theme.inkDim))
    }

    Avatar {
        anchors.centerIn: parent
        visible: mark.cloud
        label: mark.place.name || ""
        remote: mark.place.device || ""
        size: 18
        off: mark.signedOut
    }
}
