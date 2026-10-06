pragma ComponentBehavior: Bound

// What a bubble shows: its glance's live mini while parked, the glance's own card while grown, both anchored at the inner edge.
import QtQuick
import qs.glances.kit
import qs.ui

// SPEC 2.3.1: on open the mini fades out (130 ms, blur, scale 0.94) and the
// card's sections reveal on their own stagger; on close the card goes out
// first and the mini comes back at 120 ms. The card is the same component
// the island opens (GlanceCard, inBubble), kept until the bubble parks.
Item {
    id: content

    required property var bubble

    readonly property real miniWidth: miniLoader.item ? (miniLoader.item as Item).implicitWidth : 28
    readonly property GlanceCard card: cardLoader.item as GlanceCard

    // The card's outer edge would pass the window's edge minus 12 px: the
    // bubble merges and the island opens the card instead.
    function checkFit() {
        const b = bubble;
        const c = card;
        if (!c)
            return;
        const host = b.host;
        const inner = b.innerLeft ? host.cx + host.restW / 2 + 8 : host.cx - host.restW / 2 - 8;
        const out = b.innerLeft ? inner + c.implicitWidth > host.width - 12 : inner - c.implicitWidth < 12;
        if (out)
            Qt.callLater(() => b.deck.bubbles.openOnIsland(b.key));
    }

    Reveal {
        id: mini

        x: content.bubble.innerLeft ? 10 : content.width - 10 - width
        width: content.miniWidth
        height: 32
        transformOrigin: content.bubble.innerLeft ? Item.TopLeft : Item.TopRight
        shown: !content.bubble.cardOn
        delay: 120
        outDuration: 130
        fromScale: 0.94

        Loader {
            id: miniLoader

            anchors.verticalCenter: parent.verticalCenter
            opacity: content.bubble.ink.value
            sourceComponent: content.bubble.def ? content.bubble.def.mini : null
            onLoaded: {
                const it = item as Item;
                const b = content.bubble;
                if ("deck" in it)
                    it.deck = b.deck;
                if ("entry" in it)
                    it.entry = Qt.binding(() => b.entry);
                if ("screenName" in it)
                    it.screenName = b.deck.screenName;
                it.height = 32;
            }
        }
    }

    Loader {
        id: cardLoader

        x: content.bubble.innerLeft ? 0 : content.width - width
        width: content.card ? content.card.implicitWidth : 0
        height: content.card ? content.card.implicitHeight : 0
        active: content.bubble.mode === "card" || content.bubble.mode === "closing"
        sourceComponent: content.bubble.def ? content.bubble.def.card : null
        onLoaded: {
            const c = content.card;
            const b = content.bubble;
            c.deck = b.deck;
            c.entry = Qt.binding(() => b.entry);
            c.screenName = b.deck.screenName;
            c.inBubble = true;
            c.shown = Qt.binding(() => b.cardOn);
            c.closeRequested.connect(() => b.deck.bubbles.closeCard());
        }
    }
}
