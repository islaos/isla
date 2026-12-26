pragma ComponentBehavior: Bound

// The media widget: the cover as play and pause (S), titles and transport (Wide) or the whole card (Large).
import QtQuick
import qs.panel

Item {
    id: widget

    property string size: "Wide" // i18n: not text
    property bool live: false

    Loader {
        anchors.fill: parent
        sourceComponent: widget.size === "Large" ? large : widget.size === "Wide" ? wide : small // i18n: not text
    }

    Component {
        id: small

        MediaSmall {}
    }

    Component {
        id: wide

        MediaStrip {}
    }

    Component {
        id: large

        MediaCard {
            live: widget.live
            artSize: 68
            cornerRadius: 18
        }
    }
}
