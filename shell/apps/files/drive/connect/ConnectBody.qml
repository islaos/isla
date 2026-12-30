// What ConnectSheet tells the user in each phase, red when it failed.
import QtQuick
import qs.services.state
import qs.ui

Text {
    id: body

    property string phase: "name"
    property string error: ""

    text: ({
            "name": qsTr("Your browser opens Google's sign in page. The account then shows up in the sidebar as a place, and you can back up any folder from its right click menu."),
            "waiting": qsTr("Your browser opened Google's sign in page. Choose the account and allow Isla to see and add files in your Drive. Isla never sees your password."),
            "done": qsTr("It is in the sidebar under Google Drive. Back up a folder from its right click menu."),
            "failed": body.error || qsTr("Google did not answer.")
        })[body.phase]
    wrapMode: Text.Wrap
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: body.phase === "failed" ? Theme.danger : Theme.inkDim
    renderType: Theme.textRendering
}
