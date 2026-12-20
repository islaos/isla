pragma ComponentBehavior: Bound

// The Workshop page's wiring: the service's notices and key request, and the keyboard reaching a tile.
import QtQuick
import qs.services.workshop

Item {
    id: links

    required property var page
    required property var results

    Binding {
        target: WorkshopSource
        property: "pageShown"
        value: links.page.shown
    }

    Connections {
        target: links.page

        function onShownChanged() {
            if (links.page.shown)
                Workshop.show();
            else
                Workshop.hide();
        }
    }

    Connections {
        target: Workshop

        function onNotice(text) {
            links.page.view.toast(text);
        }

        function onNeedsKey() {
            if (!links.page.keyOpen)
                links.page.toggleKey();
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
