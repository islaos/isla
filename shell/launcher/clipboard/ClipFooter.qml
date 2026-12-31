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
        text: qsTrId("launcher.clipFooter.clearHistory")
        onClicked: Clipboard.clear()
    }

    KeyHint {
        x: parent.width - width - 4
        y: (32 - height) / 2
        keys: [["Enter", qsTrId("launcher.clipFooter.paste")], ["Shift+Enter", qsTrId("launcher.clipFooter.copy")], ["Delete", qsTrId("launcher.clipFooter.remove")]] // i18n: not text
    }

    Text {
        id: policy

        x: 4
        y: 40
        width: parent.width - 8
        elide: Text.ElideRight
        text: qsTrId("launcher.clipFooter.nItemSCopiesThat", Clipboard.cap)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
