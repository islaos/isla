pragma ComponentBehavior: Bound

// The notifications widget: the count (S), the latest one (Wide) or the history's header over two rows (Large).
import QtQuick
import qs.notifications
import qs.services.island
import qs.services.state

Item {
    id: widget

    property string size: "Wide" // i18n: not text
    property string screenName
    property var menu: null
    // The hub's keyboard focus: in Large 0 the header, then the rows.
    property int focusIndex: -1

    readonly property var items: NotificationCenter.history
    readonly property int rows: Math.min(items.length, size === "Large" ? 2 : size === "Wide" ? 1 : 0) // i18n: not text
    readonly property int count: size === "Large" ? 1 + rows : rows // i18n: not text

    function openScreen() {
        const d = Decks.deck(screenName);
        if (d)
            d.hub.run(() => d.openScreen("notifications"));
    }

    function activate(i) {
        const at = size === "Large" ? i - 1 : i; // i18n: not text
        if (at < 0)
            openScreen();
        else if (items[at])
            NotificationCenter.open(items[at]);
    }

    Loader {
        anchors.fill: parent
        sourceComponent: widget.size === "Large" ? large : widget.size === "Wide" ? wide : small // i18n: not text
    }

    Component {
        id: small

        NoteCount {
            count: widget.items.length
        }
    }

    Component {
        id: wide

        NoteLatest {
            host: widget
        }
    }

    Component {
        id: large

        NoteList {
            host: widget
        }
    }
}
