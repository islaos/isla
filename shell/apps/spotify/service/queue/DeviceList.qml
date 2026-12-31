// Spotify Connect devices for the drawer and the device chip: the list, refreshes, and transfers with their in-flight row.
import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.apps.spotify.service.playback

Scope {
    id: list

    required property SpotifyApi api
    required property PlayerCommands commands
    required property PlaybackState playback
    // Refreshes while true (a view is shown and the account is ready).
    property bool active: false

    // [{ id, name, type, volume, supportsVolume, isActive, isRestricted }]
    property var devices: []
    // The device a transfer is moving playback to, until Spotify confirms.
    property string transferringId: ""

    readonly property string playingOn: playback.device ? playback.device.id : ""

    function normalize(d) {
        return {
            id: d.id,
            name: d.name,
            type: d.type,
            volume: d.volume_percent === null || d.volume_percent === undefined ? 0 : d.volume_percent,
            supportsVolume: d.supports_volume === true,
            isActive: d.is_active === true,
            isRestricted: d.is_restricted === true
        };
    }

    // GET /me/player/devices; then() runs after the list is updated.
    function refresh(then) {
        api.request("GET", "/me/player/devices", {}, (status, body) => { // i18n: not text
            if (status === 200)
                list.devices = ((body && body.devices) || []).map(list.normalize);
            if (then)
                then(status === 200);
        });
    }

    // Moves playback to `deviceId`: the row spins until Spotify confirms,
    // then the list refreshes and the notice says where it plays.
    function transfer(deviceId) {
        const target = devices.find(d => d.id === deviceId);
        if (!target || target.isRestricted || target.isActive || transferringId !== "")
            return;
        transferringId = deviceId;
        commands.transfer(deviceId, undefined, true, ok => {
            list.refresh(() => {
                list.transferringId = "";
                if (ok)
                    list.commands.say(qsTrId("spotify.deviceList.playingOn").arg(target.name), "ok", "castConnected", 2600);
            });
        });
    }

    onActiveChanged: if (active)
        refresh()
    onPlayingOnChanged: if (active)
        refresh()
}
