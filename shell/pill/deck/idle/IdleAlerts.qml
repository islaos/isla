// Workspace switches and windows asking for attention flash the island.
import QtQuick
import qs.services.attention

Item {
    id: alerts

    required property var idle

    // Hyprland reports the monitor's workspace once at startup; only a
    // switch after that flashes.
    Connections {
        target: alerts.idle.deck.monitor
        enabled: !startup.running

        function onActiveWorkspaceChanged() {
            alerts.idle.flash();
        }
    }

    Connections {
        target: Attention

        function onRaised(toplevel) {
            const ws = toplevel.workspace;
            if (ws !== null && ws.monitor === alerts.idle.deck.monitor)
                alerts.idle.alert(toplevel);
        }
    }

    Timer {
        id: startup

        interval: 1500
        running: true
    }
}
