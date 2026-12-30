// What greetd says during a sign-in, handed to the GreeterAuth that asked.
import QtQuick
import Quickshell
import Quickshell.Services.Greetd

Scope {
    id: events

    required property var auth
    required property var link
    required property GreeterRestart restart

    Connections {
        target: events.link

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            events.auth.onMessage(message, error, responseRequired);
        }
        function onAuthFailure(message) {
            events.auth.onFailure();
        }
        function onReadyToLaunch() {
            events.auth.busy = false;
            events.auth.succeeded();
        }
        function onStateChanged() {
            if (events.auth.restarting && events.link.state === GreetdState.Inactive) {
                events.auth.restarting = false;
                events.restart.soon();
            }
        }
        function onError(error) {
            // The answer to the cancel of a conversation already over.
            if (events.restart.settling)
                return;
            console.warn("isla-greeter: greetd:", error); // i18n: not text
            events.auth.onFailure();
        }
    }
}
