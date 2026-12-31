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
        title: qsTrId("calendar.noneStep.noGoogleAccountInOnline")
    }
    BodyText {
        width: parent.width
        text: qsTrId("calendar.noneStep.addYourAccountThereGmail")
    }
    Row {
        spacing: 8

        ActionButton {
            accent: true
            glyph: Icons.openInNew
            text: qsTrId("calendar.noneStep.openOnlineAccounts")
            keyCap: "Enter" // i18n: not text
            onClicked: none.openGoa()
        }
        ActionButton {
            ghost: true
            text: qsTrId("calendar.noneStep.lookAgain")
            onClicked: none.scan()
        }
    }
}
