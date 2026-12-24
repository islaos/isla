// Capture's pick lists over the screen, under the bar button that opened them: the recording's audio, and Options (Delay, Show the pointer, Save to, the last capture).
import QtQuick
import qs.services.annotate
import qs.services.capture
import qs.ui

// A ContextMenu (keys, the Save to submenu, a press outside closes it) on
// Annotate's layer, which takes the whole monitor anyway; it opens as
// Capture.menu names one and gives the keyboard back to the layer when
// it closes.
Item {
    id: host

    signal done

    CaptureItems {
        id: lists
    }

    ContextMenu {
        id: menu

        panelWidth: 280
        onClosed: {
            Capture.menu = "";
            host.done();
        }
    }

    Connections {
        target: Capture

        function onMenuChanged() {
            if (Capture.menu === "") {
                menu.close();
                return;
            }
            const items = Capture.menu === "audio" ? lists.audio() : lists.options();
            menu.popup(Capture.menuX - menu.panelWidth / 2, 60, items);
        }
    }
}
