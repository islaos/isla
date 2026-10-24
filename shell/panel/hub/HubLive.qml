pragma ComponentBehavior: Bound

// The hub's live strip: each live or temporary glance in the carousel as a chip (its mini, or its glyph and name), opening it from the panel.
import QtQuick
import qs.services.display
import qs.services.island
import qs.services.state
import qs.ui

// The deck's entries of kind "live" (a call, a meeting, agents at work, a
// running timer) and "temp" (a notification, the track, a prompt, the
// timer done), in carousel order. A chip is 32 tall, radius 16, on the
// raised fill, the glance's bubble mini inside (minis carry their own
// padding) or, for a glance without one, its glyph and name; 6 apart.
// Never scrolls: the chips that fit show (`shown`), and a "+N" chip says
// how many more are in the pill. After them, the states worth a glance
// that are not glances: night light while on (`sunThermometer` in
// `warning`, "3400 K"), opening the Control center's Display page.
// Empty: 0 tall.
Item {
    id: strip

    property var deck: null
    property string screenName
    // The panel is on screen: the minis exist only then.
    property bool live: false
    // The chip the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1

    readonly property var entries: (deck ? deck.entries.filter(e => e.kind === "live" || e.kind === "temp") : []).concat(NightLight.active ? [
            {
                key: "night",
                page: "display"
            }
        ] : [])
    readonly property int count: entries.length
    // Every chip's width by entry key, for `shown`.
    property var widths: ({})
    readonly property int moreWidth: 44
    // How many chips fit, leaving room for the "+N" chip when some do not.
    readonly property int shown: {
        let used = 0;
        for (let i = 0; i < count; i++) {
            const need = used + (i > 0 ? 6 : 0) + (widths[entries[i].key] ?? 0);
            const more = i < count - 1 ? 6 + moreWidth : 0;
            if (need + more > width)
                return i;
            used = need;
        }
        return count;
    }

    implicitHeight: count > 0 ? 32 : 0

    function activate(i) {
        if (!deck || i < 0 || i >= shown)
            return;
        const e = entries[i];
        if (e.page)
            deck.hub.run(() => ControlCenter.open(deck, e.page));
        else
            deck.hub.open(e);
    }

    function setWidth(key, w) {
        if (widths[key] === w)
            return;
        const next = Object.assign({}, widths);
        next[key] = w;
        widths = next;
    }

    Row {
        spacing: 6

        Repeater {
            model: strip.entries

            delegate: Item {
                id: chip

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
                Accessible.name: (night ? "Night light, " + NightLight.warmth + " K" : strip.deck ? strip.deck.labelOf(modelData) : "") + ", open"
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
                    active: chip.hasMini && strip.live
                    sourceComponent: chip.hasMini ? chip.def.mini : null
                    onLoaded: {
                        const it = item as Item;
                        if ("deck" in it)
                            it.deck = strip.deck;
                        if ("entry" in it)
                            it.entry = Qt.binding(() => chip.modelData);
                        if ("screenName" in it)
                            it.screenName = strip.screenName;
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
                        text: strip.deck && !chip.night ? strip.deck.labelOf(chip.modelData) : ""
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        font.weight: Font.Bold
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                }

                // Night light: the warmth's digits in a 4 ch box, so the
                // chip keeps its width as it changes.
                Row {
                    id: nightChip

                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    visible: chip.night

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 14
                        color: Theme.warning
                        text: Theme.glyph.sunThermometer
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.ceil(digit.advanceWidth * 4)
                            horizontalAlignment: Text.AlignRight
                            text: NightLight.warmth
                            font.family: Theme.font
                            font.pixelSize: Theme.fs(13)
                            font.weight: Font.Bold
                            font.features: { "tnum": 1 }
                            color: Theme.ink
                            renderType: Theme.textRendering
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: " K"
                            font.family: Theme.font
                            font.pixelSize: Theme.fs(13)
                            font.weight: Font.Bold
                            color: Theme.ink
                            renderType: Theme.textRendering
                        }
                    }
                }

                HubRing {
                    shown: strip.focusIndex === chip.index
                    cornerRadius: 16
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: strip.activate(chip.index)
                }
            }
        }

        // The ones that did not fit: still in the pill, live glances always are.
        Rectangle {
            width: strip.moreWidth
            height: 32
            radius: 16
            color: Theme.raised
            visible: strip.shown < strip.count

            Accessible.role: Accessible.StaticText
            Accessible.name: (strip.count - strip.shown) + " more in the pill"

            Text {
                anchors.centerIn: parent
                text: "+" + (strip.count - strip.shown)
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    // One tabular digit at the chips' size, for the night light's 4 ch box.
    TextMetrics {
        id: digit

        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        text: "0"
    }
}
