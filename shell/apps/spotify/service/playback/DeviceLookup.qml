// Finds the Connect device a command should target: the active one, this machine's (spotifyd), or any unrestricted one.
import QtQuick
import Quickshell

Scope {
    id: root

    required property var commands

    // Calls the wanted Connect device back with its id: the active one, the
    // configured `device_name`, or any unrestricted device.
    function withDevice(cb) {
        commands.api.request("GET", "/me/player/devices", {}, (status, body) => { // i18n: not text
            const list = (body && body.devices) || [];
            const pick = list.find(d => d.is_active && !d.is_restricted) || list.find(d => d.name === root.commands.deviceName && !d.is_restricted) || list.find(d => !d.is_restricted);
            if (pick)
                cb(pick.id);
            else if (status === 200)
                root.commands.noDevice();
            else
                root.commands.sayError(status, body);
        });
    }

    // Calls back with the id of this machine's Connect device (`device_name`).
    function withHere(cb) {
        commands.api.request("GET", "/me/player/devices", {}, (status, body) => { // i18n: not text
            const list = (body && body.devices) || [];
            const here = list.find(d => d.name === root.commands.deviceName && !d.is_restricted);
            if (here)
                cb(here.id);
            else if (status === 200 && !list.some(d => !d.is_restricted))
                root.commands.noDevice();
            else if (status === 200)
                root.commands.say(qsTrId("spotify.deviceLookup.isOfflineIsSpotifydRunning").arg(root.commands.deviceName), "error", "speakerOff");
            else
                root.commands.sayError(status, body);
        });
    }
}
