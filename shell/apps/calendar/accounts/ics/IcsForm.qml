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
        title: "Read " + form.account.label + " through its secret address"
        sub: "Read only · updates every 15 min"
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
    Item {
        width: parent.width
        visible: form.phase !== ""
        implicitHeight: verdict.implicitHeight

        Glyph {
            y: 1
            text: form.phase === "ok" ? Icons.checkCircle : form.phase === "reading" ? Icons.loading : Icons.alertCircle
            size: 15
            color: form.phase === "ok" ? Theme.success : form.phase === "reading" ? Theme.inkFaint : Theme.danger
        }
        BodyText {
            id: verdict

            x: 23
            width: parent.width - x
            size: 12.5
            line: 17
            color: form.phase === "bad" || form.phase === "failed" ? Theme.danger : Theme.inkDim
            text: {
                if (form.phase === "ok")
                    return "<font color=\"" + Theme.ink + "\"><b>Valid secret address.</b></font> Read just now: " + form.count + " events from " + form.account.label + ".";
                if (form.phase === "reading")
                    return "Reading the address…";
                if (form.phase === "failed")
                    return "Could not read this address" + (form.message !== "" ? ": " + form.message : ".");
                return form.message;
            }
        }
    }
    NoteBox {
        width: parent.width
        glyph: Icons.alertCircle
        glyphColor: Theme.warning
        text: "Your admin can also turn secret addresses off; then there is no way to read the calendar from outside."
    }
    Row {
        spacing: 8

        ActionButton {
            accent: true
            text: "Use this address"
            keyCap: "Enter"
            available: form.phase === "ok"
            onClicked: form.use()
        }
        ActionButton {
            ghost: true
            text: "Back"
            onClicked: form.back()
        }
    }
}
