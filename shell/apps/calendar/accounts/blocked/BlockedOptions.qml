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
        title: card.account.label + " blocked by the admin"
        sub: card.account.email + " · " + Rules.kindLabel(card.account)
    }
    BodyText {
        width: parent.width
        text: "The admin of the " + card.account.label + " account does not let third party apps access the calendar (GNOME's sign in included)."
    }
    Column {
        width: parent.width
        spacing: 6

        OptionRow {
            width: parent.width
            accent: true
            glyph: Icons.rss
            title: "Use the secret address (ICS), read only"
            sub: "You see the events; replies and new events stay in the browser."
            onClicked: card.ics()
        }
        OptionRow {
            width: parent.width
            glyph: card.copied ? Icons.check : Icons.copy
            tail: Icons.copy
            title: card.copied ? "Request copied" : "Copy a request for the admin"
            sub: card.copied ? "Paste it in the support chat or email." : "A short note asking to allow access."
            onClicked: card.copyRequest()
        }
        OptionRow {
            width: parent.width
            glyph: Icons.eyeOff
            tail: Icons.eyeOff
            title: "Hide " + card.account.label
            sub: "Leaves Isla; you can show it again in Calendars and accounts."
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
            text: "Google: " + (card.account.reason || "admin_policy_enforced")
            font.family: "DejaVu Sans Mono"
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            KeyCap {
                text: "Esc"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "close"
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
