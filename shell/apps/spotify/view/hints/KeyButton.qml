// A Spotify circle button with its keyboard focus ring and its Alt key hint.
import QtQuick
import qs.apps.spotify.kit
import qs.ui

// CircleButton plus a FocusRing (on keyboard focus) and a KeyTip showing
// `keyHint` while `showKeys` (Alt held), on `hintSide`.
CircleButton {
    id: button

    property string keyHint
    property bool showKeys: false
    property string hintSide: "tucked"

    FocusRing {
        shown: button.activeFocus
        radius: button.diameter / 2
    }

    KeyTip {
        side: button.hintSide
        text: button.keyHint
        shown: button.showKeys && button.keyHint !== ""
    }
}
