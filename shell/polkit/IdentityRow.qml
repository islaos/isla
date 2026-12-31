pragma ComponentBehavior: Bound

// The polkit dialog's user choice when more than one user may answer: "Authenticate as" and a small button per user, the chosen one on the accent.
import QtQuick
import qs.control.parts
import qs.services.polkit
import qs.services.state

// polkitd lists every user allowed to answer (the members of wheel, root);
// the agent starts with the user running the island. A pick starts the
// helper again for that user (Polkit.pick). Hidden with a single user.
Column {
    id: picker

    // The keyboard's stop: "user:<uid>" or "".
    property string focusKey
    readonly property var users: Polkit.current ? Polkit.current.identities : []

    visible: users.length > 1
    spacing: 8

    Text {
        text: qsTrId("polkit.identityRow.authenticateAs")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: picker.users

            PillButton {
                required property var modelData

                small: true
                text: Polkit.login(modelData)
                primary: modelData.uid === Polkit.identity
                available: !Polkit.busy
                focused: picker.focusKey === "user:" + modelData.uid
                onClicked: Polkit.pick(modelData.uid)
            }
        }
    }
}
