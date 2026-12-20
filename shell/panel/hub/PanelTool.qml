// A quiet 32 px panel tool button carrying its tooltip text and the hub's keyboard focus ring.
import QtQuick
import qs.ui

CircleButton {
    id: tool

    property string tipTitle
    property string tipHint: ""
    property bool focused: false

    diameter: 32
    quiet: true
    label: tipTitle

    HubRing {
        shown: tool.focused
        cornerRadius: tool.width / 2
    }
}
