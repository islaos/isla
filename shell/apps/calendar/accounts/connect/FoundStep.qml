pragma ComponentBehavior: Bound

// The connect card's list of Google accounts found in GNOME Online Accounts, with Done.
import QtQuick
import qs.apps.calendar.accounts.parts

Column {
    id: found

    property var accounts: []
    // Switch state per account id; missing means on.
    property var picks: ({})
    readonly property bool anyPicked: accounts.some(a => a.state !== "calendarOff" && picks[a.id] !== false)

    signal toggled(string id, bool on)
    signal enable(string id)
    signal finish
    signal openGoa

    spacing: 14

    StepHead {
        width: parent.width
        glyph: Icons.calCheck
        tone: "accent"
        title: "Found " + found.accounts.length + (found.accounts.length === 1 ? " Google account" : " Google accounts")
    }
    BodyText {
        width: parent.width
        text: "When on, the account's calendar shows in Isla. You can change it later in Calendars and accounts."
    }
    Column {
        width: parent.width
        spacing: 4

        Repeater {
            model: found.accounts

            FoundRow {
                required property var modelData

                account: modelData
                picked: found.picks[modelData.id] !== false
                onToggled: on => found.toggled(modelData.id, on)
                onEnable: found.enable(modelData.id)
            }
        }
    }
    Row {
        spacing: 8

        ActionButton {
            accent: true
            text: "Done"
            keyCap: "Enter"
            available: found.anyPicked
            onClicked: found.finish()
        }
        ActionButton {
            ghost: true
            glyph: Icons.openInNew
            text: "Open Online Accounts"
            onClicked: found.openGoa()
        }
    }
}
