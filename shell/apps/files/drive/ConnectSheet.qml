pragma ComponentBehavior: Bound

// Connecting a Google account: name it, continue in the browser, wait for Google, then done or failed.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.drive.connect
import qs.apps.files.sheets
import qs.ui

// connect() asks for the account's name in Files, then `driveConnect`
// opens Google's sign in page; reconnect(remote) starts at the browser
// step for an account that is signed out. The steps follow the
// `driveConnect` events for that remote; Open browser again first waits
// for the core to stop the old sign in.
Sheet {
    id: sheet

    // "name", "waiting", "done" or "failed".
    property string phase: "name"
    property string remote: ""
    property string error: ""
    property bool again: false
    // From Open browser again until the new sign in has started: the old
    // one's events are not this sheet's.
    property bool restarting: false

    function connect() {
        phase = "name";
        remote = "";
        again = false;
        field.text = Files.drive.accounts.length === 0 ? "Personal" : ""; // i18n: not text
        open = true;
        field.focusAll();
    }

    function reconnect(name) {
        again = true;
        remote = name;
        field.text = Files.drive.labelOf(name);
        open = true;
        start();
    }

    function start() {
        error = "";
        phase = "waiting";
        const started = (ok, result) => {
            sheet.restarting = false;
            if (ok && !sheet.open)
                Files.drive.cancelConnect(result);
            else if (ok)
                sheet.remote = result;
            else
                sheet.fail(String(result));
        };
        if (again)
            Files.drive.reconnect(remote, started);
        else
            Files.drive.connect(field.text.trim(), started);
    }

    function fail(text) {
        error = text;
        phase = "failed";
    }

    function restart() {
        const old = remote;
        if (!again)
            remote = "";
        error = "";
        phase = "waiting";
        restarting = true;
        if (old === "") {
            start();
            return;
        }
        Files.drive.cancelConnect(old, () => {
            if (sheet.open)
                sheet.start();
            else
                sheet.restarting = false;
        });
    }

    function close() {
        if (phase === "waiting" && remote !== "")
            Files.drive.cancelConnect(remote);
        open = false;
    }

    function accept() {
        if (phase === "name" && field.text.trim() !== "")
            start();
        else if (phase !== "waiting")
            close();
    }

    cardWidth: 460
    onDismissed: close()
    onAccepted: accept()

    ConnectEvents {
        sheet: sheet
    }

    ConnectHead {
        phase: sheet.phase
        again: sheet.again
        name: field.text.trim()
    }

    ConnectBody {
        width: parent.width
        phase: sheet.phase
        error: sheet.error
    }

    ConnectSteps {
        width: parent.width
        phase: sheet.phase
    }

    Text {
        visible: !sheet.again
        text: qsTrId("files.connectSheet.nameInFiles")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    ConnectName {
        id: field

        width: parent.width
        visible: !sheet.again
        locked: sheet.phase !== "name"
        remote: sheet.remote
    }

    ConnectButtons {
        width: parent.width
        sheet: sheet
        name: field.text
    }
}
