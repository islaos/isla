// A blocked account's card: why, then the three ways out (secret address, ask the admin, hide) and the API reason.
import QtQuick
import Quickshell
import qs.services.state
import qs.apps.calendar
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

CardFrame {
    id: card

    devName: "blocked"

    required property var account
    property bool copied: false

    signal ics

    function copyRequest() {
        Quickshell.clipboardText = Rules.adminRequest(account.email);
        copied = true;
    }

    function hide() {
        CalendarStore.setConnected(account.id, false);
        done();
    }

    Keys.onEscapePressed: done()

    StepHead {
        width: parent.width
        glyph: Icons.shieldLock
        tone: "danger"
        title: qsTrId("calendar.blockedOptions.blockedByTheAdmin").arg(card.account.label)
        sub: card.account.email + " · " + Rules.kindLabel(card.account)
    }
    BodyText {
        width: parent.width
        text: qsTrId("calendar.blockedOptions.theAdminOfTheAccount").arg(card.account.label)
    }
    Column {
        width: parent.width
        spacing: 6

        OptionRow {
            width: parent.width
            accent: true
            glyph: Icons.rss
            title: qsTrId("calendar.blockedOptions.useTheSecretAddressIcs")
            sub: qsTrId("calendar.blockedOptions.youSeeTheEventsReplies")
            onClicked: card.ics()
        }
        OptionRow {
            width: parent.width
            glyph: card.copied ? Icons.check : Icons.copy
            tail: Icons.copy
            title: card.copied ? qsTrId("calendar.blockedOptions.requestCopied") : qsTrId("calendar.blockedOptions.copyARequestForThe")
            sub: card.copied ? qsTrId("calendar.blockedOptions.pasteItInTheSupport") : qsTrId("calendar.blockedOptions.aShortNoteAskingTo")
            onClicked: card.copyRequest()
        }
        OptionRow {
            width: parent.width
            glyph: Icons.eyeOff
            tail: Icons.eyeOff
            title: qsTrId("calendar.blockedOptions.hide").arg(card.account.label)
            sub: qsTrId("calendar.blockedOptions.leavesIslaYouCanShow")
            onClicked: card.hide()
        }
    }
    Rectangle {
        width: parent.width
        visible: card.copied
        implicitHeight: quote.implicitHeight + 20
        radius: 12
        color: Theme.input
        border.width: 1
        border.color: Theme.line

        BodyText {
            id: quote

            x: 12
            y: 10
            width: parent.width - 24
            size: 12
            line: 16
            text: Rules.adminRequest(card.account.email)
        }
    }
    Item {
        width: parent.width
        implicitHeight: 18

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Google: " + (card.account.reason || "admin_policy_enforced") // i18n: not text
            font.family: "DejaVu Sans Mono" // i18n: not text
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            KeyCap {
                text: "Esc" // i18n: not text
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("calendar.blockedOptions.close")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
