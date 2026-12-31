pragma ComponentBehavior: Bound

// The ICS setup form: three steps to find the secret address, the paste field checked live, the admin note, Use this address and Back.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

// A well formed address is tried at once through CalendarStore.setIcs (the
// helper fetches it, stores it and puts the account in "ics"); the count
// it read is the check line. `tested` says whether that switch happened, so
// the card can undo it when the person leaves without "Use this address".
Column {
    id: form

    required property var account
    // "" | "bad" | "reading" | "ok" | "failed"
    property string phase: ""
    property string message: ""
    property int count: 0
    property bool tested: false
    property string tried: ""

    signal use
    signal back

    function focusField() {
        field.focusInput();
    }

    function paste(url) {
        field.setText(url);
        check();
    }

    function reset() {
        tryTimer.stop();
        field.text = "";
        phase = "";
        tested = false;
        tried = "";
    }

    function check() {
        const url = field.text.trim();
        const r = Rules.icsCheck(url);
        tryTimer.stop();
        if (!r) {
            phase = "";
        } else if (!r.ok) {
            phase = "bad";
            message = r.message;
        } else if (url !== tried) {
            phase = "reading";
            tryTimer.restart();
        }
    }

    function tryAddress() {
        const url = field.text.trim();
        tried = url;
        CalendarStore.setIcs(account.id, url, (ok, result) => {
            if (url !== form.tried)
                return;
            form.phase = ok ? "ok" : "failed";
            form.count = ok ? result.count : 0;
            form.message = ok ? "" : (result && result.message) || "";
            form.tested = form.tested || ok;
        });
    }

    spacing: 14

    Timer {
        id: tryTimer

        interval: 300
        onTriggered: form.tryAddress()
    }

    StepHead {
        width: parent.width
        glyph: Icons.rss
        title: qsTr("Read %1 through its secret address").arg(form.account.label)
        sub: qsTr("Read only · updates every 15 min")
    }
    IcsSteps {
        width: parent.width
        email: form.account.email || ""
    }
    UrlField {
        id: field

        width: parent.width
        onEdited: form.check()
        onAccepted: form.phase === "ok" && form.use()
    }
    IcsVerdict {
        width: parent.width
        phase: form.phase
        message: form.message
        count: form.count
        label: form.account.label
    }
    NoteBox {
        width: parent.width
        glyph: Icons.alertCircle
        glyphColor: Theme.warning
        text: qsTr("Your admin can also turn secret addresses off; then there is no way to read the calendar from outside.")
    }
    Row {
        spacing: 8

        ActionButton {
            accent: true
            text: qsTr("Use this address")
            keyCap: "Enter" // i18n: not text
            available: form.phase === "ok"
            onClicked: form.use()
        }
        ActionButton {
            ghost: true
            text: qsTr("Back")
            onClicked: form.back()
        }
    }
}
