pragma ComponentBehavior: Bound

// The Google accounts of SetupSheet as cards, two to a row; the clicked one is chosen.
import QtQuick
import qs.apps.files
import qs.apps.files.drive.setup

Flow {
    id: flow

    // The device of the chosen account.
    property string remote: ""
    // Bytes the backup needs, shown against each account's space.
    property real need: 0

    // An account card was clicked.
    signal chosen(string device)

    spacing: 10

    Repeater {
        model: Files.drive.accounts

        AccountCard {
            required property var modelData

            width: (flow.width - 10) / 2
            place: modelData
            need: flow.need
            selected: flow.remote === modelData.device
            onClicked: flow.chosen(modelData.device)
        }
    }
}
