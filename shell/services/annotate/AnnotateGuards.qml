// What ends an Annotate session on its own: the "unavailable" notice timing out, the lock screen, the monitor going away; plus the "Copied" reset timer.
import QtQuick
import Quickshell
import qs.services.core

Scope {
    id: root

    required property var session

    function armGone() {
        gone.restart();
    }

    function stopGone() {
        gone.stop();
    }

    function armCopied() {
        copiedReset.restart();
    }

    Timer {
        id: gone

        interval: 2400
        onTriggered: root.session.finish()
    }

    Timer {
        id: copiedReset

        interval: 1600
        onTriggered: root.session.copied = false
    }

    // The lock screen takes the keyboard: a session open under it ends,
    // so no focus grab or layer waits behind it for the unlock.
    Connections {
        target: IslaSystem

        function onLockedChanged() {
            if (IslaSystem.locked)
                root.session.cancel();
        }
    }

    // Its monitor gone (unplugged, powered off), the session goes with it
    // in any phase: the layer and its writer are gone too, so a Done being
    // written would never report back.
    Connections {
        target: Quickshell

        function onScreensChanged() {
            const s = root.session;
            if (s.active && !Quickshell.screens.some(m => m.name === s.screen))
                s.finish();
        }
    }
}
