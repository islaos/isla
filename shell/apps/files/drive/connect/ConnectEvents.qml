// Feeds the `driveConnect` events of the account being connected into ConnectSheet's phase.
import QtQuick
import qs.apps.files

Connections {
    id: events

    // The ConnectSheet that waits on the sign in.
    required property var sheet

    target: Files.drive

    function onConnectEvent(message) {
        const sheet = events.sheet;
        if (message.remote !== sheet.remote || sheet.phase !== "waiting" || sheet.restarting)
            return;
        if (message.state === "done" || message.state === "failed") {
            sheet.phase = message.state;
            sheet.error = message.error || "";
        } else if (message.state === "cancelled") {
            sheet.fail(qsTrId("files.connectEvents.theSignInWasCancelled"));
        }
    }
}
