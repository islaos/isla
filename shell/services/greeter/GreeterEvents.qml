// What greetd says during a sign-in, handed to the GreeterAuth that asked.
import QtQuick
import Quickshell
import Quickshell.Services.Greetd

Scope {
    id: events

    required property var auth
    required property var link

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
                events.auth.begin();
            }
        }
        function onError(error) {
            console.warn("isla-greeter: greetd:", error);
            events.auth.onFailure();
        }
    }
}
