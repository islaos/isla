// The clipboard mode's foot: Clear history and the keys on one row, what the history keeps on a dim line under them.
import QtQuick
import qs.control.parts
import qs.launcher.parts
import qs.services.clipboard
import qs.services.state
import qs.ui

// 8 below the row, so neither crowds the button.
Item {
    id: footer

    height: 32 + 8 + policy.implicitHeight
    visible: Clipboard.loaded

    PillButton {
        small: true
        text: "Clear history"
        onClicked: Clipboard.clear()
    }

    KeyHint {
        x: parent.width - width - 4
        y: (32 - height) / 2
        keys: [["Enter", "paste"], ["Shift+Enter", "copy"], ["Delete", "remove"]]
    }

    Text {
        id: policy

        x: 4
        y: 40
        width: parent.width - 8
        elide: Text.ElideRight
        text: Clipboard.cap + " items. Copies that apps mark as passwords are skipped."
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
