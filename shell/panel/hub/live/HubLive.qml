pragma ComponentBehavior: Bound

// The hub's live strip: each live or temporary glance in the carousel as a chip (its mini, or its glyph and name), opening it from the panel.
import QtQuick
import qs.services.display
import qs.services.island
import qs.panel.hub
import qs.services.state
import qs.ui

// The deck's entries of kind "live" (a call, a meeting, a running
// timer) and "temp" (a notification, the track, the timer
// done), in carousel order. A chip is 32 tall, radius 16, on the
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

            delegate: LiveChip {
                strip: strip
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
            Accessible.name: qsTrId("panel.hubLive.nMoreInThePill", strip.count - strip.shown)

            Text {
                anchors.centerIn: parent
                text: "+" + (strip.count - strip.shown)
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
