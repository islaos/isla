// Volume and mute for the Spotify transport: debounced volume commands, and mute as volume 0 with the level remembered.
import QtQuick
import Quickshell

Scope {
    id: root

    required property PlaybackState playback
    required property PlayerCommands commands

    function setVolume(percent) {
        if (!playback.device || !playback.device.supportsVolume)
            return;
        playback.muted = false;
        sendVolume(percent);
    }

    function sendVolume(percent) {
        playback.volume = Math.round(Math.max(0, Math.min(100, percent)));
        playback.pendingVolume = playback.volume;
        volumeDebounce.restart();
    }

    // Spotify has no mute: remember the level, send 0, and send the level
    // back on unmute.
    function toggleMute() {
        if (!playback.device || !playback.device.supportsVolume)
            return;
        if (playback.muted) {
            playback.muted = false;
            sendVolume(playback.muteLevel > 0 ? playback.muteLevel : 50);
            return;
        }
        playback.muteLevel = playback.volume;
        playback.muted = true;
        sendVolume(0);
    }

    Timer {
        id: volumeDebounce

        interval: 220
        onTriggered: {
            const value = root.playback.pendingVolume;
            root.commands.command("PUT", "/me/player/volume", { // i18n: not text
                volume_percent: value
            }, null, () => {
                if (root.playback.pendingVolume === value)
                    root.playback.pendingVolume = -1;
                return false;
            });
        }
    }
}
