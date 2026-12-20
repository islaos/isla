// The contact lookup behind a recipients line: asks the account for addresses once typing pauses.
import QtQuick
import qs.apps.mail
import "../draft.js" as Draft

// `owner` is the RecipientField whose typed text it reads and whose
// `matches` it fills. The query waits 150 ms of quiet typing.
Timer {
    id: ask

    required property var owner

    interval: 150
    onTriggered: {
        const q = ask.owner.typed;
        if (q.length < 2) {
            ask.owner.matches = [];
            return;
        }
        MailStore.contacts(q, people => {
            if (q === ask.owner.typed) {
                ask.owner.matches = (people || []).filter(p => !ask.owner.people.some(x => Draft.same(x.email, p.email))).slice(0, 4);
                ask.owner.pick = 0;
            }
        });
    }
}
