// A ContextMenu column that scales in from its top-left corner (0.96 to 1, 120 ms) and out (80 ms); instant under reduced motion.
import QtQuick
import qs.services.state
import qs.ui

MenuPanel {
    id: panel

    property bool shown: false

    scale: shown ? 1 : 0.96
    transformOrigin: Item.TopLeft

    Behavior on scale {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : panel.shown ? 120 : 80
            easing.type: Easing.OutCubic
        }
    }
}
