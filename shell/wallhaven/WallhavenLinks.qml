// The Wallhaven page's wiring: notices become toasts, and moving the keys over the tiles scrolls the grid to the focused one.
import QtQml
import Quickshell
import qs.services.wallhaven

Scope {
    id: links

    required property var page
    required property var results

    Connections {
        target: Wallhaven

        function onNotice(text) {
            links.page.view.toast(text);
        }
    }

    Connections {
        target: links.page.view.keys

        function onIndexChanged() {
            const i = links.page.view.keys.indexIn("tiles");
            if (i >= 0)
                links.results.reveal(i);
        }
    }

}
