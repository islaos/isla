pragma ComponentBehavior: Bound

// An account read through its secret address: what works and what does not, the refresh rhythm, refresh now and change the address.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui
import qs.apps.calendar
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

Column {
    id: active

    required property var account

    signal change

    spacing: 14

    StepHead {
        width: parent.width
        glyph: Icons.rss
        title: qsTr("%1 is read only (ICS)").arg(active.account.label)
        sub: {
            const at = active.account.syncedAt ? active.account.syncedAt.getTime() : 0;
            const age = Rules.ago(at, Clock.now.getTime());
            return age !== "" ? qsTr("Secret address · updated %1").arg(age) : qsTr("Secret address");
        }
    }
    Grid {
        width: parent.width
        columns: 2
        columnSpacing: 12
        rowSpacing: 6

        Repeater {
            model: [
                {
                    on: true,
                    text: qsTr("See events and details")
                },
                {
                    on: true,
                    text: qsTr("Join meetings with a Meet link")
                },
                {
                    on: false,
                    text: qsTr("Reply to invites")
                },
                {
                    on: false,
                    text: qsTr("Create or edit events in this account")
                }
            ]

            Item {
                id: can

                required property var modelData

                width: (active.width - 12) / 2
                implicitHeight: label.implicitHeight

                Glyph {
                    y: 1
                    text: can.modelData.on ? Icons.check : Icons.close
                    size: 14
                    color: can.modelData.on ? Theme.success : Theme.inkFaint
                }
                BodyText {
                    id: label

                    x: 21
                    width: parent.width - x
                    size: 12.5
                    line: 16
                    color: can.modelData.on ? Theme.inkDim : Theme.inkFaint
                    text: can.modelData.text
                }
            }
        }
    }
    NoteBox {
        width: parent.width
        glyph: Icons.refresh
        text: qsTr("Isla fetches the address every 15 min. Changes made in the browser may take that long to show.")
    }
    Row {
        spacing: 8

        ActionButton {
            glyph: Icons.refresh
            text: qsTr("Refresh now")
            onClicked: CalendarStore.refresh()
        }
        ActionButton {
            ghost: true
            text: qsTr("Change address")
            onClicked: active.change()
        }
    }
}
