// A plugin's helper process: JSON lines through isla-plugin's guard, with backoff and a give up after repeated exits.
import QtQuick
import Quickshell
import qs.services.core
import "../services/plugins/rules.js" as Rules

Scope {
    id: helper

    property string dir
    property var argv: []
    property string name
    property var settings: ({})
    readonly property alias running: core.available
    // Why it is off for good, "" while it may run.
    property string failure: ""
    property int crashes: 0

    // Every event the helper sends, `ready` aside.
    signal message(var message)

    // callback(ok, result or error code, message)
    function request(cmd, args, callback) {
        if (failure !== "" || !core.wanted) {
            callback?.(false, "unavailable", failure);
            return;
        }
        core.request(cmd, args, callback);
    }

    function start() {
        core.wanted = true;
    }

    function stop() {
        retry.stop();
        core.wanted = false;
    }

    function giveUp(reason) {
        failure = reason;
        console.warn(name + ": " + reason);
        stop();
    }

    function exited() {
        steady.stop();
        if (!core.wanted)
            return;
        // Stopped here so CoreProcess does not restart at its own pace.
        core.wanted = false;
        crashes++;
        const wait = Rules.backoff(crashes);
        if (wait < 0)
            return giveUp("the helper keeps exiting"); // i18n: not text
        retry.interval = wait * 1000;
        retry.start();
    }

    function receive(event) {
        if (event.event === "ready") {
            // Ahead of the requests that waited for the helper.
            core.available = true;
            core.request("settings", {
                values: helper.settings
            });
            core.markReady();
            steady.restart();
        } else if (event.event === "failed") {
            giveUp(String(event.reason).slice(0, 200));
        } else {
            helper.message(event);
        }
    }

    onSettingsChanged: if (core.available)
        core.request("settings", {
            values: settings
        })

    CoreProcess {
        id: core

        binary: Quickshell.env("ISLA_PLUGIN_BIN") || "isla-plugin" // i18n: not text
        argv: [binary, "helper", helper.dir].concat(helper.argv)
        name: helper.name
        onEvent: event => helper.receive(event)
        onStopped: helper.exited()
        onFailedChanged: if (failed)
            helper.giveUp("the helper did not say ready within 3 s") // i18n: not text
    }

    Timer {
        id: retry

        onTriggered: core.wanted = true
    }

    // A minute up clears the count.
    Timer {
        id: steady

        interval: 60000
        onTriggered: helper.crashes = 0
    }
}
