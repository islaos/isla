pragma ComponentBehavior: Bound

// One chip of the hub's live strip: the glance's bubble mini, or its glyph and name, or the night light; opens it on click.
import QtQuick
import qs.services.display
import qs.panel.hub
import qs.services.state
import qs.ui

Item {
    id: chip

    required property var strip
    required property var modelData
    required property int index
    readonly property bool night: modelData.key === "night"
    readonly property var def: strip.deck && !night ? strip.deck.defOf(modelData) : null
    readonly property bool hasMini: def !== null && def.mini !== null

    width: night ? nightChip.implicitWidth + 24 : hasMini ? mini.width + 8 : fallback.implicitWidth + 24
    height: 32
    visible: index < strip.shown
    onWidthChanged: strip.setWidth(modelData.key, width)
    Component.onCompleted: strip.setWidth(modelData.key, width)

    Accessible.role: Accessible.Button
    Accessible.name: night ? qsTrId("panel.liveChip.nightLightKOpen").arg(NightLight.warmth) : qsTrId("panel.liveChip.open").arg(strip.deck ? strip.deck.labelOf(modelData) : "")
    Accessible.onPressAction: strip.activate(index)

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: mouse.pressed ? Theme.fillPress : mouse.containsMouse ? Theme.fillHover : Theme.raised
    }

    Loader {
        id: mini

        x: 4
        height: 32
        active: chip.hasMini && chip.strip.live
        sourceComponent: chip.hasMini ? chip.def.mini : null
        onLoaded: {
            const it = item as Item;
            if ("deck" in it)
                it.deck = chip.strip.deck;
            if ("entry" in it)
                it.entry = Qt.binding(() => chip.modelData);
            if ("screenName" in it)
                it.screenName = chip.strip.screenName;
            it.height = 32;
        }
    }

    Row {
        id: fallback

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        visible: !chip.hasMini && !chip.night

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            text: chip.def ? chip.def.glyph : ""
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.strip.deck && !chip.night ? chip.strip.deck.labelOf(chip.modelData) : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    NightChipLabel {
        id: nightChip

        x: 12
        visible: chip.night
    }

    HubRing {
        shown: chip.strip.focusIndex === chip.index
        cornerRadius: 16
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.strip.activate(chip.index)
    }
}
