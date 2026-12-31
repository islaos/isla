// The polkit dialog's buttons, right aligned: Cancel (quiet) and Authenticate (primary), which shows the loading bar inside its own width while the password is checked; both are off meanwhile.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.polkit

// HANDOFF "Button" and "States", loading. Authenticate keeps its width
// while checking (its label gives way to the bar), so nothing beside it
// moves.
Item {
    id: buttons

    // The keyboard's stop: "cancel", "authenticate" or "".
    property string focusKey

    signal authenticate

    implicitHeight: 36

    Row {
        anchors.right: parent.right
        spacing: 8

        PillButton {
            // A request that failed before any password only closes.
            text: Polkit.failed ? qsTrId("polkit.polkitButtons.close") : qsTrId("polkit.polkitButtons.cancel")
            available: !Polkit.busy
            focused: buttons.focusKey === "cancel"
            onClicked: Polkit.cancel()
        }

        Item {
            width: sizer.implicitWidth
            height: 36

            // Measures the button with its label, so the bar replaces it
            // in place.
            PillButton {
                id: sizer

                visible: false
                text: qsTrId("polkit.polkitButtons.authenticate")
            }

            PillButton {
                anchors.fill: parent
                text: Polkit.busy ? "" : qsTrId("polkit.polkitButtons.authenticate")
                primary: true
                // Only while the helper asks: a password typed earlier
                // waits in the field.
                available: Polkit.asked && !Polkit.busy
                focused: buttons.focusKey === "authenticate"
                onClicked: buttons.authenticate()
            }

            LoadingBar {
                anchors.centerIn: parent
                width: parent.width - 32
                visible: Polkit.busy
                label: qsTrId("polkit.polkitButtons.checking")
            }
        }
    }
}
