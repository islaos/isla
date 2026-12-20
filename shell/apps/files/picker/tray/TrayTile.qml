// One square tile of the picker strip: thumbnail or glyph and name, pick ring and number, click to pick.
import QtQuick
import qs.apps.files
import qs.apps.files.picker.tray.tile
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: cell

    required property var modelData
    required property int index
    required property TrayController controller
    required property real factor
    // Whether the tray has the keyboard, for the cursor ring.
    required property bool trayFocused
    readonly property int order: controller.orderOf(modelData.path)
    readonly property bool media: modelData.kind === "image" || modelData.kind === "video" || modelData.kind === "pdf"
    readonly property bool isCursor: index === controller.cursor
    // Over a picture the chips are black and white in both modes.
    readonly property color shade: "#000000"
    readonly property color ring: "#ffffff"
    readonly property real r: Math.round(14 * factor)

    // A click; the tray takes the keyboard back before acting on it.
    signal focusRequested

    scale: mouse.pressed ? 0.97 : 1

    Behavior on scale {
        NumberAnimation {
            duration: 120
        }
    }

    FileThumb {
        id: thumb

        anchors.fill: parent
        entry: cell.modelData
        size: "x-large"
        radius: cell.r
        glyphOnly: !cell.media
        visible: hasImage
    }

    TrayTileFallback {
        anchors.fill: parent
        visible: !thumb.hasImage
        entry: cell.modelData
        factor: cell.factor
        radius: cell.r
        hovered: mouse.containsMouse
    }

    // Videos say so in a corner (over the picture: a black chip, white
    // glyph, in both modes).
    Rectangle {
        visible: cell.modelData.kind === "video" && thumb.hasImage
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Math.round(6 * cell.factor)
        width: Math.round(22 * cell.factor)
        height: width
        radius: Math.round(7 * cell.factor)
        color: Qt.alpha(cell.shade, 0.6)

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.play
            size: Math.round(13 * cell.factor)
            color: cell.ring
        }
    }

    // Picked: an accent ring. Under the keyboard cursor: an ink one.
    Rectangle {
        anchors.fill: parent
        radius: cell.r
        color: "transparent"
        border.width: cell.order > 0 ? Math.round(3 * cell.factor) : 2
        border.color: cell.order > 0 ? Theme.accent : Qt.alpha(Theme.ink, 0.85)
        visible: cell.order > 0 || (cell.isCursor && cell.trayFocused)
    }

    TrayTileBadge {
        visible: !cell.modelData.dir
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Math.round(7 * cell.factor)
        factor: cell.factor
        order: cell.order
        hasImage: thumb.hasImage
        lit: mouse.containsMouse || cell.isCursor || cell.media
        shade: cell.shade
        ring: cell.ring
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            cell.focusRequested();
            cell.controller.click(cell.modelData, cell.index, mouse.button === Qt.MiddleButton);
        }
    }
}
