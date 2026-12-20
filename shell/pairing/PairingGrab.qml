// Tells the pairing service whether the card holds the keyboard, while it shows.
import QtQuick
import qs.services.bluetooth

// Whether the card holds the keyboard (and so the island's focus grab,
// whose end on an outside click declines it): the scrim then leaves the
// click to the grab, so one click never declines two requests.
Item {
    id: grab

    property bool shown
    property bool keyboard

    Binding {
        when: grab.shown
        target: Pairing
        property: "cardKeyboard"
        value: grab.keyboard
        restoreMode: Binding.RestoreValue
    }
}
