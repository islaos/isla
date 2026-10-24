// One window in the switcher (HANDOFF "Slice 10"): its preview, app icon and title; selected wears the fill and a 2 px accent ring inside, hover the fill.
import QtQuick
import Quickshell.Widgets
import qs.services.desktop
import qs.services.state
import qs.ui.motion

Item {
    id: thumb

    // The HyprlandToplevel.
    property var toplevel: null
    property bool selected: false
    // The switcher is up, or fading.
    property bool capturing: false
    // In the strip's view, or next to it.
    property bool inView: true
    // Its preview was captured: it stays while the switcher is up, so a
    // thumbnail scrolled past keeps its frame. With 30 windows only the
    // few in view capture, each one a whole window's buffer.
    property bool seen: false
    readonly property bool wantsCapture: capturing && inView

    readonly property string appId: !toplevel ? "" : toplevel.wayland ? toplevel.wayland.appId : String(toplevel.lastIpcObject?.class ?? "")
    readonly property var named: AppIcons.forClass(appId)

    onWantsCaptureChanged: if (wantsCapture)
        seen = true
    onCapturingChanged: if (!capturing)
        seen = false
    Component.onCompleted: seen = wantsCapture

    signal picked

    width: 200
    height: 156

    // One fill for selected and hovered, so the two never stack while the
    // selection moves onto or off a hovered thumbnail.
    HoverFill {
        radius: 22
        color: Theme.fill
        on: thumb.selected || area.hot
    }

    WindowPreview {
        x: 8
        y: 8
        toplevel: thumb.toplevel
        icon: thumb.named.icon
        capturing: thumb.capturing && (thumb.inView || thumb.seen)
    }

    Row {
        x: 12
        y: 124
        height: 20
        spacing: 8

        IconImage {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 20
            backer.sourceSize.width: actualSize * Theme.ui
            backer.sourceSize.height: actualSize * Theme.ui
            source: thumb.named.icon
            asynchronous: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: thumb.width - 12 - 12 - 20 - 8
            text: (thumb.toplevel ? thumb.toplevel.title : "") || thumb.named.app
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    // The ring sits inside the item, over the fill.
    Rectangle {
        anchors.fill: parent
        radius: 22
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: thumb.selected
    }

    MotionArea {
        id: area

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: thumb.picked()
    }
}
