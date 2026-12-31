pragma Singleton

// The lock screen's power buttons: Suspend at once (the screen is locked already), Restart and Shut down after a 10 s countdown on the card, each a logind call through busctl.
import QtQuick
import Quickshell
import Quickshell.Io

// HANDOFF "Slice 14": Restart and Shut down ask first, as the island's
// countdown does (Session.qml), on the lock card itself; Suspend locks
// nothing extra. The calls go to logind (`Manager.Suspend`, `Reboot`,
// `PowerOff`) without interaction: a polkit prompt would open behind the
// lock where nobody sees it, so a call polkit would ask about fails, and
// the card says so. The lock process asks isla-system nothing: it runs
// without the island.
Singleton {
    id: root

    readonly property int seconds: 10
    // The countdown on the card: "reboot" or "poweroff", its deadline (ms),
    // whether its call is out, and logind's words when it failed.
    property string action: ""
    property real deadline: 0
    property bool running: false
    property string error: ""

    function suspend() {
        if (!calling.running)
            run("Suspend"); // i18n: not text
    }

    function ask(a) {
        if (!["reboot", "poweroff"].includes(a) || action !== "")
            return;
        error = "";
        running = false;
        deadline = Date.now() + seconds * 1000;
        action = a;
    }

    function cancel() {
        if (running)
            return;
        action = "";
        error = "";
    }

    function now() {
        if (action === "" || running)
            return;
        running = true;
        error = "";
        run(action === "reboot" ? "Reboot" : "PowerOff"); // i18n: not text
    }

    function run(method) {
        calling.method = method;
        calling.running = true;
    }

    // Logind accepted: the machine goes down (or to sleep, and wakes up
    // still locked); the countdown ends either way.
    function finished(ok, message) {
        if (calling.method === "Suspend") { // i18n: not text
            if (!ok)
                console.warn("isla-lock: suspend failed:", message); // i18n: not text
            return;
        }
        running = false;
        if (ok)
            action = "";
        else
            error = message || qsTrId("lock.lockPower.logindRefused");
    }

    Timer {
        interval: Math.max(1, root.deadline - Date.now())
        running: root.action !== "" && root.error === "" && !root.running
        onTriggered: root.now()
    }

    Process {
        id: calling

        property string method: ""

        command: ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", method, "b", "false"] // i18n: not text
        stderr: StdioCollector {
            id: err
        }
        onExited: code => root.finished(code === 0, err.text.trim().replace(/^Call failed: /, ""))
    }
}
