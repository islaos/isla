// What starts and ends a Capture from outside: the Print keys' custom events, and Annotate's session ending or changing phase.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.annotate

Scope {
    id: root

    required property var session

    // Print and Super+Shift+S's custom event (modules/hyprland.lua).
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data.startsWith("isla-capture ")) // i18n: not text
                root.session.command(event.data.substring(13));
        }
    }

    Connections {
        target: Annotate

        function onActiveChanged() {
            if (!Annotate.active)
                root.session.reset();
        }

        function onPhaseChanged() {
            root.session.shootDirect();
        }
    }
}
