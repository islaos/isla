// One button of the floating camera's pill: a quiet 28 px circle that Tab reaches, with the keyboard ring.
import QtQuick
import qs.panel.hub
import qs.ui

CircleButton {
    id: key

    diameter: 28
    glyphSize: 16
    dim: true
    activeFocusOnTab: visible

    HubRing {
        shown: key.activeFocus
        cornerRadius: 14
    }
}
