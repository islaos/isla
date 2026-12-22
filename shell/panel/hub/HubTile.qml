// One glance on the hub: its name over its bubble mini on a raised tile; a click or Enter opens the glance's card.
import QtQuick
import qs.services.state
import qs.ui
import "../../services/i18n/fill.js" as Fill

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
    signal menuRequested

    Accessible.role: Accessible.Button
    Accessible.name: Fill.fill(qsTr("%1, open"), [def.label])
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

        // A glance with no mini of its own (def.hub, def.mini): its glyph, 13 px in
        // a tone picked from its name, leads the value as in the mock.
        Glyph {
            id: lead

            readonly property var tone: [Theme.accent, Theme.success, Theme.warning, Theme.attention, Theme.danger][tile.def.name.length % 5]

            anchors.verticalCenter: parent.verticalCenter
            visible: mini.sourceComponent === null
            size: 13
            text: tile.def.glyph
            color: tone
        }

        Text {
            x: mini.sourceComponent === null ? lead.width + 5 : mini.width + 6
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
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => mouse.button === Qt.RightButton ? tile.menuRequested() : tile.activated()
    }
}
