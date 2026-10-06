// The notifications screen activity: Pendentes, then today's history, mark all read, and a back chevron to the panel.
import QtQuick
import qs.pill

// Stub owned by the panel slice (gestures SPEC 2.2, 2.2.1).
Activity {
    required property var deck
    required property string screenName

    name: "notifications"
    priority: 50
    wanted: deck.openView === "notifications"
    keyboard: true
    radius: 34
    implicitWidth: 420
    implicitHeight: 200
    onDismissRequested: deck.close("outside")
}
