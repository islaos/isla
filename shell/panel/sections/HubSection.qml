// An inset hub section: full width less 12 each side, settling from 0.97.
import QtQuick
import qs.ui

// The panel's sections stack up as these; `y` and `height` are set by the panel.
Reveal {
    x: 12
    width: parent ? parent.width - 24 : 0
    fromScale: 0.97
}
