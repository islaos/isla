// The island window's input mask: the pill and whatever hangs from it, so every other click reaches the windows below.
import QtQuick
import Quickshell
import qs.apps.files.picker
import qs.pill

// The pill, the picker's neck and body while they are out, what hangs
// around the island (bubbles, ears, the menu card) and the Keep open
// button while it is out.
Region {
    id: mask

    // The pill (IslaShape); Region's own `shape` is its geometry kind.
    required property Item pill
    required property PickBud pick
    required property IslandAround around
    required property KeepOpen keep

    item: pill

    Region {
        item: mask.pick.visible ? mask.pick.neckItem : null
    }
    Region {
        item: mask.pick.visible ? mask.pick.bodyItem : null
    }
    Region {
        item: mask.around.maskItems[0] ?? null
    }
    Region {
        item: mask.around.maskItems[1] ?? null
    }
    Region {
        item: mask.around.maskItems[2] ?? null
    }
    Region {
        item: mask.around.maskItems[3] ?? null
    }
    Region {
        item: mask.around.maskItems[4] ?? null
    }
    Region {
        item: mask.around.maskItems[5] ?? null
    }
    Region {
        item: mask.around.toastItem
    }
    Region {
        item: mask.keep.maskItem
    }
}
