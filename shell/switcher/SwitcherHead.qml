// The switcher's head: the selected window's title and its workspace on the left, the keys that drive the switcher on the right.
import QtQuick
import qs.services.state
import "switcher.js" as Order

Item {
    id: head

    // The selected HyprlandToplevel, or null, and the workspace of its
    // group (taken when armed, so a restore during the fade keeps it).
    property var window: null
    property var workspace: null

    component Hint: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    implicitHeight: 40

    Column {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: hints.x - 16 - x
        spacing: 4

        Text {
            width: parent.width
            text: head.window ? head.window.title : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            text: head.workspace ? Order.label(head.workspace) : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: hints

        x: head.width - width - 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Keycap {
            key: "Tab" // i18n: not text
        }
        Hint {
            //: After the Tab key: it selects the next window.
            text: qsTrId("switcher.switcherHead.next")
        }
        Keycap {
            key: "Shift+Tab" // i18n: not text
        }
        Hint {
            //: After Shift+Tab: it selects the window before.
            text: qsTrId("switcher.switcherHead.back")
        }
        Keycap {
            key: "Esc" // i18n: not text
        }
        Hint {
            //: After the Esc key.
            text: qsTrId("switcher.switcherHead.cancelReleaseAltToSwitch")
        }
    }
}
