// A stand-in for Quickshell's Greetd when no greetd runs (the sandbox, ISLA_GREETER_MOCK=1): the same signals and calls, the password `isla` signs in, and launching only logs.
import QtQuick
import Quickshell.Services.Greetd

// Answers like greetd does: a password prompt at once, a verdict 900 ms
// after the answer (authFailure for a wrong one), then readyToLaunch.
QtObject {
    id: mock

    property int state: GreetdState.Inactive
    property string pending: ""

    signal authMessage(string message, bool error, bool responseRequired, bool echoResponse)
    signal authFailure(string message)
    signal readyToLaunch
    signal launched
    signal error(string error)

    function createSession(user) {
        state = GreetdState.Authenticating;
        asking.restart();
    }

    function cancelSession() {
        state = GreetdState.Inactive;
    }

    function respond(response) {
        pending = response;
        verdict.restart();
    }

    function launch(command, environment, quit) {
        console.info("isla-greeter mock: launch", command.join(" ")); // i18n: not text
        state = GreetdState.Launched;
        launched();
    }

    property Timer asking: Timer {
        interval: 80
        onTriggered: mock.authMessage("Password: ", false, true, false) // i18n: not text
    }

    property Timer verdict: Timer {
        interval: 900
        onTriggered: {
            if (mock.pending === "isla") {
                mock.state = GreetdState.ReadyToLaunch;
                mock.readyToLaunch();
            } else {
                mock.state = GreetdState.Inactive;
                mock.authFailure("Authentication failure"); // i18n: not text
            }
        }
    }
}
