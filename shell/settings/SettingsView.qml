// The "Configurações da ilha" activity: the island's settings (gestures SPEC 8) as one card.
import QtQuick
import qs.pill

// Stub owned by the panel slice.
Activity {
    required property var deck
    required property string screenName

    name: "settings"
    priority: 50
    wanted: deck.openView === "settings"
    keyboard: true
    radius: 34
    implicitWidth: 420
    implicitHeight: 200
    onDismissRequested: deck.close("outside")
}
