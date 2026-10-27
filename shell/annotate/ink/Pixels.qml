pragma ComponentBehavior: Bound

// Pixelate's areas over the backdrop and under the strokes: one block per area the canvas holds, and the one being dragged.
import QtQuick
import Isla.Ink

// The list changes only as an area is added or goes (InkCanvas.pixels),
// so the blocks are made then; the dragged one only moves.
Item {
    id: pixels

    required property Item backdrop
    required property InkCanvas ink

    Repeater {
        model: pixels.ink.pixels

        PixelBlock {
            required property rect modelData

            backdrop: pixels.backdrop
            area: modelData
        }
    }

    PixelBlock {
        backdrop: pixels.backdrop
        area: pixels.ink.pixelDraft
    }
}
