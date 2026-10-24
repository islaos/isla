// One glance on the hub: its name over its bubble mini on a raised tile; a click or Enter opens the glance's card.
import QtQuick
import qs.services.state
import qs.ui

// 48 tall, radius 16. The name (11 px, ink dim) sits 7 from the top and
// the glance's own mini (its `hub`, else the bubble's, 32 tall) under it, never wider
// than the tile (a long one, Lyrics' line, elides), then the glance's
// hubText() if it has one, elided; both only exist while `live` (the
// panel on screen), so a closed panel costs nothing.
Item {
    id: tile

    // The glance (GlanceDef) and the entry its mini reads.
    required property var def
    required property var entry
    property var deck: null
    property string screenName
    property bool live: false
    property bool focused: false

    signal activated

    Accessible.role: Accessible.Button
    Accessible.name: def.label + ", open"
    Accessible.onPressAction: tile.activated()

    // The hover and press fills laid on the panel's sheet as opaque colours,
    // so the fade from the raised tile never passes through a darker grey.
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: mouse.pressed ? Theme.over(Theme.fillPress, Theme.sheet) : mouse.containsMouse ? Theme.over(Theme.fillHover, Theme.sheet) : Theme.raised

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    Text {
        x: 12
        y: 7
        width: tile.width - 24
        elide: Text.ElideRight
        text: tile.def.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Item {
        id: area

        x: 6
        y: 16
        width: tile.width - 12
        height: 32
        clip: true

        Loader {
            id: mini

            height: 32
            active: tile.live
            sourceComponent: tile.def.hub ?? tile.def.mini
            onLoaded: {
                const it = item as Item;
                if ("deck" in it)
                    it.deck = tile.deck;
                if ("entry" in it)
                    it.entry = Qt.binding(() => tile.entry);
                if ("screenName" in it)
                    it.screenName = tile.screenName;
                it.height = 32;
                it.width = Qt.binding(() => Math.min(it.implicitWidth, area.width));
            }
        }

        Text {
            x: mini.width + 6
            anchors.verticalCenter: parent.verticalCenter
            width: area.width - x - 6
            elide: Text.ElideRight
            text: tile.live ? tile.def.hubText(tile.entry) : ""
            textFormat: Text.PlainText
            visible: text !== "" && width > 16
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    HubRing {
        shown: tile.focused
        cornerRadius: 16
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.activated()
    }
}
