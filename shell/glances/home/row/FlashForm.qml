// Home's workspace flash form: the workspace strip, the clock and, when a window asks for attention, its app icon and name.
import QtQuick
import Quickshell.Widgets
import qs.glances.home
import qs.services.attention
import qs.services.state
import qs.ui

Row {
    id: flash

    property var monitor: null

    leftPadding: 8
    rightPadding: 16
    spacing: 14
    height: 32

    WorkspaceStrip {
        anchors.verticalCenter: parent.verticalCenter
        monitor: flash.monitor
    }

    ClockText {}

    // A window on this monitor asks for attention (Attention): its
    // app icon 14 and "{App} asks for attention", 8 apart.
    Row {
        id: alert

        readonly property var window: flash.monitor ? Attention.on(flash.monitor) : null
        readonly property var named: Attention.named(window)

        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        visible: window !== null

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 14
            backer.sourceSize.width: actualSize * Theme.ui
            backer.sourceSize.height: actualSize * Theme.ui
            source: alert.named.icon
            visible: alert.named.icon !== ""
            asynchronous: true
        }

        // A window title standing in for its app may be long: the
        // name stops at 200 px and ends in an ellipsis, and "asks
        // for attention" always shows after it, a space apart.
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            AlertText {
                width: Math.min(implicitWidth, 200)
                text: Attention.name(alert.window)
                elide: Text.ElideRight
            }

            AlertText {
                //: After the name of the window that wants attention.
                text: qsTrId("glances.flashForm.asksForAttention")
            }
        }
    }

    // The alert's words: the name is the window's own, so never markup.
    component AlertText: Text {
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.attention
        renderType: Theme.textRendering
    }
}
