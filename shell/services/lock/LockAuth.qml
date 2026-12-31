pragma Singleton

// The lock screen's password check: one PAM conversation on the isla-lock service, waiting for the password, each prompt and message PAM sends, its state for every screen's form, and `succeeded`, which unlocks.
import QtQuick
import Quickshell
import Quickshell.Services.Pam

// PAM reads `isla-lock` in /etc/pam.d (NixOS: the module's
// security.pam.services.isla-lock). ISLA_LOCK_PAM_DIR moves that
// directory for the sandbox's fake PAM (tools/lock/sandbox-lock.sh); the
// isla-lock wrapper pins it to /etc/pam.d whatever its environment holds.
//
// The conversation starts as the lock does and waits on PAM's prompt, so
// submit() answers it at once and the password never sits in a property:
// it goes from the field to respond() and the field clears. `busy` from a
// submit until PAM answers: it completes, or asks again (a second factor,
// a re-prompt), which ends `busy` and clears every field (`prompted`).
// `message` is what PAM said besides its first prompt (a second prompt's
// text, fprintd's "Place your finger", faillock's lockout), `messageIsError`
// when PAM marks it an error. `failure` is "wrong" (a wrong password, or
// too many) or "error" (PAM itself failed, or refused before asking) until
// the next try; `tries` counts the failed submits, so every screen's form
// clears and shakes.
//
// A conversation starts again at once only after a submit's failure. One
// that ends without a submit (a module that refuses before asking, such as
// faillock during a lockout), or that cannot start at all (a missing
// config), starts again on the next submit, or after a backoff (5 s,
// doubling to 60 s), never in a loop.
Singleton {
    id: root

    property bool busy: false
    property string failure: ""
    property int tries: 0
    property string message: ""
    property bool messageIsError: false
    // A prompt waits for an answer.
    readonly property bool ready: pam.active && pam.responseRequired && !busy
    // Prompts in this conversation; the first is the password's own.
    property int prompts: 0
    // A submit found no prompt yet: the field submits again on the next.
    property bool waiting: false
    property int backoff: 5000

    signal succeeded
    signal prompted

    function begin() {
        if (pam.active)
            return;
        prompts = 0;
        message = "";
        messageIsError = false;
        if (!pam.start()) {
            console.warn("isla-lock: PAM did not start"); // i18n: not text
            failure = "error";
            later();
        }
    }

    function later() {
        retry.interval = backoff;
        backoff = Math.min(60000, backoff * 2);
        retry.start();
    }

    // False when no prompt waits: the field keeps the password, and
    // `prompted` asks for it once one does.
    function submit(password) {
        if (password === "")
            return false;
        if (!ready) {
            waiting = true;
            retry.stop();
            begin();
            return false;
        }
        waiting = false;
        busy = true;
        failure = "";
        message = "";
        pam.respond(password);
        return true;
    }

    // Typing again: the last failure's line gives way to Caps Lock's.
    function clearFailure() {
        if (!busy && !messageIsError)
            failure = "";
    }

    function completed(result) {
        const submitted = busy;
        busy = false;
        if (result === PamResult.Success) {
            backoff = 5000;
            succeeded();
            return;
        }
        // Nothing was typed: never "That password did not work".
        failure = submitted && (result === PamResult.Failed || result === PamResult.MaxTries) ? "wrong" : "error";
        if (submitted) {
            tries++;
            Qt.callLater(begin);
        } else {
            later();
        }
    }

    PamContext {
        id: pam

        config: "isla-lock"
        configDirectory: Quickshell.env("ISLA_LOCK_PAM_DIR") || "/etc/pam.d" // i18n: not text

        onPamMessage: {
            if (pam.responseRequired) {
                root.prompts++;
                root.busy = false;
                // PAM asks: it works again, the next failure waits 5 s.
                root.backoff = 5000;
                root.prompted();
            }
            const own = pam.responseRequired && root.prompts === 1;
            root.message = own ? "" : pam.message.trim();
            root.messageIsError = !own && pam.messageIsError;
        }
        onCompleted: result => root.completed(result)
        // i18n: not text
        onError: error => console.warn("isla-lock: PAM error", error)
    }

    // A conversation that ended without a submit starts again later.
    Timer {
        id: retry

        onTriggered: root.begin()
    }
}
