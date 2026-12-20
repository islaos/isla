pragma ComponentBehavior: Bound

// The status strips of the Agenda card: offline, and an account that needs care (reauth, blocked or ICS).
import QtQuick
import qs.glances.parts
import qs.services.calendar

// A revealed section; hidden when no strip applies. A strip's account
// button asks the host for that account's card.
Section {
    id: slot

    readonly property var strips: {
        const n = Calendar.notice;
        const out = [];
        if (Calendar.status === "offline" || (n && n.kind === "offline"))
            out.push("offline");
        if (n && ["reauth", "blocked", "ics"].indexOf(n.kind) >= 0)
            out.push(n.kind);
        return out;
    }

    signal accountCard(string kind, string accountId)

    visible: strips.length > 0

    Column {
        width: parent.width
        spacing: 6

        Repeater {
            model: slot.strips

            delegate: StatusStrip {
                required property string modelData

                kind: modelData
                onAccountCard: (kind, accountId) => slot.accountCard(kind, accountId)
            }
        }
    }
}
