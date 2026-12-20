// What hangs around the island outside the pill: bubbles, ears and the quick actions card, and their input regions.
import QtQuick
import qs.notifications.undo
import qs.pill.bubbles
import qs.pill.menu
import qs.pill.glances

// Fills the window. IslaWindow adds `maskItems` to its input mask, so the
// pointer reaches each bubble, ear and the menu card and nothing else.
Item {
    id: around

    required property var deck
    // The window's IslaShape: bubbles and the menu hang from its edges.
    required property var shape

    // Up to six rects: bubbles and ears (BubbleLayer), the menu card.
    // The confirm toast while it shows (Clear all's Undo), else null.
    readonly property Item toastItem: toast.showing ? toast : null
    readonly property var maskItems: bubbles.maskItems.concat(menu.maskItems)

    BubbleLayer {
        id: bubbles

        anchors.fill: parent
        deck: around.deck
        shape: around.shape
    }

    GlanceDots {
        anchors.fill: parent
        deck: around.deck
        shape: around.shape
    }

    QuickActions {
        id: menu

        anchors.fill: parent
        deck: around.deck
        shape: around.shape
    }

    // Floats 18 below the body, centred on it; the island does not grow.
    UndoToast {
        id: toast

        screenName: around.deck.screenName
        x: Math.round(around.shape.x + around.shape.shoulder + (around.shape.bodyWidth - width) / 2)
        y: around.shape.y + around.shape.bodyHeight + 18
    }
}
