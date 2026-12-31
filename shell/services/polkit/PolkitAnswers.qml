// What the user does with a polkit request: send the password, Cancel or Esc, pick another identity. The password goes out through submit() and nowhere else, and is never kept.
import QtQuick
import qs.services.core

QtObject {
    id: root

    // The Polkit singleton.
    required property var polkit
    // When the last request ended, for the Esc guard.
    property real endedAt: 0

    function started() {
        if (Date.now() - endedAt < 1000)
            escGuard.restart();
    }

    function ended() {
        endedAt = Date.now();
    }

    // Sends `text` (the field's) as the response; false when it did not go
    // (empty, or the helper is not asking yet), so the field keeps its
    // text. The field empties once isla-system took it (`cleared`); a
    // `notAsked` (the helper stopped asking first) leaves it, to send again
    // at the next prompt.
    function submit(text) {
        if (polkit.current === null || !polkit.asked || polkit.busy || polkit.failed || !IslaSystem.available)
            return false;
        if (text === "") {
            polkit.error = qsTrId("polkit.polkitAnswers.typeYourPasswordToAllow");
            return false;
        }
        const id = polkit.current.request;
        polkit.busy = true;
        polkit.asked = false;
        polkit.error = "";
        polkit.pamError = "";
        polkit.notice = "";
        IslaSystem.request("polkitAnswer", {
            request: id,
            response: text
        }, (ok, code) => {
            if (polkit.current === null || polkit.current.request !== id)
                return;
            if (ok) {
                polkit.cleared();
                return;
            }
            polkit.busy = false;
            if (code === "notAsked")
                return;
            polkit.error = qsTrId("polkit.polkitAnswers.couldNotCheckThePassword");
            polkit.cleared();
        });
        return true;
    }

    // Cancel, Close, a click outside: ends the request, or dismisses one
    // that failed (isla-system then lets the next one through).
    function cancel() {
        if (polkit.current === null)
            return;
        IslaSystem.request("polkitCancel", {
            request: polkit.current.request
        }, null);
        polkit.end();
    }

    // Esc: as cancel(), except in the first 600 ms of a card that came
    // right after another, so a quick second Esc meant for the first one
    // never ends it too.
    function pressEscape() {
        if (!escGuard.running)
            cancel();
    }

    // Authenticate as another of the request's users: the helper starts
    // again for them.
    function pick(uid) {
        if (polkit.current === null || uid === polkit.identity || polkit.busy || polkit.failed)
            return;
        polkit.identity = uid;
        polkit.asked = false;
        polkit.error = "";
        polkit.pamError = "";
        polkit.cleared();
        IslaSystem.request("polkitIdentity", {
            request: polkit.current.request,
            uid: uid
        }, null);
    }

    property Timer escGuard: Timer {
        interval: 600
    }
}
