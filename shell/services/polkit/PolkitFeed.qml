// What drives Polkit: isla-system's polkit events (a request, its prompt, messages, failure and end) forwarded to the singleton that owns the request's state.
import QtQuick
import Quickshell
import qs.services.core
import "polkit.js" as Words

Scope {
    id: root

    // The Polkit singleton.
    required property var polkit

    function mine(m) {
        return polkit.current !== null && m.request === polkit.current.request;
    }

    function handle(m) {
        if (m.event === "polkitRequest")
            polkit.begin(m);
        else if (!mine(m))
            return;
        else if (m.event === "polkitPrompt") {
            polkit.prompt = m.prompt;
            polkit.echo = m.echo === true;
            polkit.asked = true;
            polkit.busy = false;
        } else if (m.event === "polkitMessage") {
            if (m.error)
                polkit.pamError = m.text;
            else
                polkit.notice = m.text;
        } else if (m.event === "polkitFailed") {
            polkit.busy = false;
            polkit.error = Words.failed(polkit.pamError);
            polkit.pamError = "";
            polkit.cleared();
        } else if (m.event === "polkitEnd") {
            if (m.result === "failed")
                polkit.fail(m.reason ?? "");
            else
                polkit.end();
        }
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "polkitAgent")
                root.polkit.registered = m.registered === true;
            else if (m.event.startsWith("polkit"))
                root.handle(m);
        }

        function onStopped() {
            root.polkit.registered = false;
            root.polkit.end();
        }
    }
}
