// The connect card when GNOME Online Accounts holds no Google account: open the panel or look again.
import QtQuick
import qs.apps.calendar.accounts.parts

Column {
    id: none

    signal openGoa
    signal scan

    spacing: 14

    StepHead {
        width: parent.width
        glyph: Icons.accountAlert
        title: "No Google account in Online Accounts"
    }
    BodyText {
        width: parent.width
        text: "Add your account there (Gmail or Google Workspace) and leave Calendar on. Isla notices on its own when it shows up."
    }
    Row {
        spacing: 8

        ActionButton {
            accent: true
            glyph: Icons.openInNew
            text: "Open Online Accounts"
            keyCap: "Enter"
            onClicked: none.openGoa()
        }
        ActionButton {
            ghost: true
            text: "Look again"
            onClicked: none.scan()
        }
    }
}
