// The media widget's Wide form: cover, title over artist, previous, play and next.
import QtQuick
import qs.panel.media
import qs.services.state
import qs.services.system
import qs.ui

Item {
    Artwork {
        id: art

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        size: 48
        radius: 12
        source: Media.art
    }

    MediaTitles {
        x: art.x + art.width + 10
        anchors.verticalCenter: parent.verticalCenter
        width: transport.x - x - 10
    }

    MediaTransport {
        id: transport

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
    }
}
