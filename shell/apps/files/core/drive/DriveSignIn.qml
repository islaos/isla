// Signing in to a Google account: the browser step and its events.
import QtQuick

DriveCommands {
    id: signIn

    // The remote whose sign in is waiting on the browser, or "".
    property string connecting: ""

    signal connectEvent(var message)

    function connect(label, callback) {
        core.request("driveConnect", {
            "label": label
        }, (ok, result) => {
            if (ok)
                signIn.connecting = result.remote;
            if (callback)
                callback(ok, ok ? result.remote : result);
        });
    }

    // `callback(ok, remoteOrError)`, like `connect`.
    function reconnect(remote, callback) {
        connecting = remote;
        core.request("driveReconnect", {
            "remote": remote
        }, (ok, result) => {
            if (!ok && signIn.connecting === remote)
                signIn.connecting = "";
            if (callback)
                callback(ok, ok ? remote : result);
        });
    }

    // `then()` runs once the core has stopped the sign in and sent its
    // `cancelled` event.
    function cancelConnect(remote, then) {
        if (connecting === remote)
            connecting = "";
        core.request("driveConnectCancel", {
            "remote": remote
        }, () => {
            if (then)
                then();
        });
    }

    // A `driveConnect` event. Once an account is back the core makes the
    // backups it held for being signed out due again; they run as
    // scheduled runs, with Mirror's dry run guard.
    function connectUpdate(message) {
        if (message.state === "waiting")
            connecting = message.remote;
        else if (connecting === message.remote)
            connecting = "";
        connectEvent(message);
    }
}
