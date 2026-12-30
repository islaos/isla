// The Workshop page's head button: opens the Steam Web API key form.
import QtQuick
import qs.control.parts
import qs.services.state

RoundButton {
    label: qsTr("API key, kept in the keyring")
    glyph: Theme.glyph.key
}
