// The connect card's intro: why GNOME Online Accounts, open it or look for accounts already there.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Column {
    id: intro

    signal openGoa
    signal scan

    spacing: 14

    StepHead {
        width: parent.width
        glyph: Icons.calAccount
        tone: "accent"
        title: qsTrId("calendar.introStep.connectYourGoogleCalendar")
    }
    BodyText {
        width: parent.width
        text: qsTrId("calendar.introStep.islaUsesGnomesAccountsOnline")
    }
    Column {
        width: parent.width
        spacing: 8

        ActionButton {
            width: parent.width
            accent: true
            glyph: Icons.openInNew
            text: qsTrId("calendar.introStep.openOnlineAccounts")
            keyCap: "Enter" // i18n: not text
            onClicked: intro.openGoa()
        }
        ActionButton {
            width: parent.width
            ghost: true
            glyph: Icons.magnify
            text: qsTrId("calendar.introStep.alreadyConnectedLookForAccounts")
            onClicked: intro.scan()
        }
    }
    Item {
        width: parent.width
        implicitHeight: fine.implicitHeight

        Glyph {
            y: 1
            text: Icons.lock
            size: 14
            color: Theme.inkFaint
        }
        BodyText {
            id: fine

            x: 17
            width: parent.width - x
            size: 12
            line: 16
            color: Theme.inkFaint
            text: qsTrId("calendar.introStep.islaNeverSeesYourPassword")
        }
    }
}
