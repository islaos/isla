// The "Disconnect Work from Isla?" confirmation card: the account stays in GNOME, Isla stops reading it.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

// The card only: its host dims what is behind and centres it. In the app
// it reads the account id from view.sheetData and clears view.sheet when
// it closes; in the island panel the panel sets `accountId` and listens to
// closed(). Disconnect moves the default to another usable account
// first; with none left the store reports signed out.
Rectangle {
    id: sheet

    property var view: null
    property string accountId: view && view.sheetData ? String(view.sheetData) : ""
    property real pad: 20
    readonly property var account: Rules.byId(CalendarStore.accounts, accountId)

    signal closed

    function close() {
        if (view) {
            view.sheet = "";
            view.sheetData = null;
        }
        closed();
    }

    function disconnect() {
        const a = account;
        if (!a)
            return close();
        if (a.isDefault) {
            const next = CalendarStore.accounts.find(x => x.id !== a.id && Rules.usable(x));
            if (next)
                CalendarStore.setDefault(next.id);
        }
        CalendarStore.setConnected(a.id, false);
        if (view)
            view.toast(qsTrId("calendar.disconnectSheet.disconnectedFromIsla").arg(a.label));
        close();
    }

    implicitWidth: 460
    implicitHeight: column.implicitHeight + 2 * pad
    radius: 24
    color: Theme.raised
    border.width: 1
    border.color: Theme.border

    // Clicks on the card stay on it.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column

        x: sheet.pad
        y: sheet.pad
        width: sheet.width - 2 * sheet.pad
        spacing: 12

        Rectangle {
            width: 40
            height: 40
            radius: 12
            color: Theme.dangerTint

            Glyph {
                anchors.centerIn: parent
                text: Icons.accountRemove
                size: 20
                color: Theme.danger
            }
        }
        Text {
            width: parent.width
            text: qsTrId("calendar.disconnectSheet.disconnectFromIsla").arg(sheet.account ? sheet.account.label : "")
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            lineHeight: Math.round(22 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Theme.textRendering
        }
        BodyText {
            width: parent.width
            text: qsTrId("calendar.disconnectSheet.theAccountStaysInGnome")
        }
        Item {
            width: parent.width
            height: 34 + 4

            Row {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 8

                ActionButton {
                    ghost: true
                    text: qsTrId("calendar.disconnectSheet.cancel")
                    keyCap: "Esc" // i18n: not text
                    onClicked: sheet.close()
                }
                ActionButton {
                    danger: true
                    text: qsTrId("calendar.disconnectSheet.disconnect")
                    onClicked: sheet.disconnect()
                }
            }
        }
    }
}
