pragma ComponentBehavior: Bound

// The connect card while GNOME's panel is open: three static hints (or the re-auth line) and the way back.
import QtQuick
import "../../../../services/i18n/fill.js" as Fill
import qs.apps.calendar.accounts.parts

// Isla cannot see inside the GNOME window, so the hints never advance: the
// card moves on only when the accounts change on D-Bus.
Column {
    id: waiting

    // The account being signed in again, or null for a new one.
    property var account: null

    signal reopen
    signal cancel

    spacing: 14

    StepHead {
        width: parent.width
        glyph: Icons.loading
        tone: "accent"
        spin: true
        title: qsTrId("calendar.waitingStep.waitingForOnlineAccounts")
    }
    BodyText {
        width: parent.width
        text: waiting.account ? Fill.fill(qsTrId("calendar.waitingStep.signInToAgainIn"), [waiting.account.label, waiting.account.email]) : qsTrId("calendar.waitingStep.addAGoogleAccountAnd")
    }
    Column {
        width: parent.width
        visible: !waiting.account
        spacing: 6

        Repeater {
            model: [qsTrId("calendar.waitingStep.pickGoogleInTheList"), qsTrId("calendar.waitingStep.signInWithYourAccount"), qsTrId("calendar.waitingStep.keepCalendarCheckedAndAllow")]

            Row {
                id: hint

                required property string modelData
                required property int index

                height: 28
                spacing: 10

                NumDot {
                    anchors.verticalCenter: parent.verticalCenter
                    text: String(hint.index + 1)
                }
                BodyText {
                    anchors.verticalCenter: parent.verticalCenter
                    wrapMode: Text.NoWrap
                    text: hint.modelData
                }
            }
        }
    }
    Row {
        spacing: 8

        ActionButton {
            glyph: Icons.openInNew
            text: qsTrId("calendar.waitingStep.openAgain")
            onClicked: waiting.reopen()
        }
        ActionButton {
            ghost: true
            text: qsTrId("calendar.waitingStep.cancel")
            keyCap: "Esc" // i18n: not text
            onClicked: waiting.cancel()
        }
    }
}
