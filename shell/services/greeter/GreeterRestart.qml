// When the greeter opens its next greetd conversation: after a failed or cancelled one, or later, backing off, when greetd itself failed.
import QtQuick

// Quickshell sends greetd a cancel with every failure, and greetd answers
// it (often with an error, the PAM worker being gone already). Read during
// a new conversation that answer would end it, or pass for a right
// password, so the next one waits until it is in; `settling` meanwhile.
QtObject {
    id: root

    readonly property bool settling: settle.running
    property int backoff: 5000

    signal due

    function soon() {
        retry.stop();
        settle.restart();
    }

    function later() {
        retry.interval = backoff;
        backoff = Math.min(60000, backoff * 2);
        retry.start();
    }

    // The session did not start and the card has left, with nothing on screen
    // to try again with: end the greeter, and greetd starts a new one.
    function fresh() {
        console.warn("isla-greeter: the session did not start, starting over"); // i18n: not text
        Qt.quit();
    }

    function reset() {
        backoff = 5000;
    }

    readonly property Timer settle: Timer {
        interval: 700
        onTriggered: root.due()
    }

    readonly property Timer retry: Timer {
        onTriggered: root.due()
    }
}
