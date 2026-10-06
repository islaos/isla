// One square tile of the picker strip: thumbnail or glyph and name, pick ring and number, click to pick.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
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

    // No picture: the kind's glyph with the name under it.
    Rectangle {
        anchors.fill: parent
        visible: !thumb.hasImage
        radius: cell.r
        color: mouse.containsMouse ? Theme.fillHover : Theme.fill

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.18)
            text: cell.modelData.dir ? FileIcons.kinds.folder : FileIcons.kind(cell.modelData)
            color: FileIcons.tint(cell.modelData)
            size: Math.round(parent.height * 0.34)
        }

        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Math.round(8 * cell.factor)
            horizontalAlignment: Text.AlignHCenter
            text: cell.modelData.name
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(11.5 * cell.factor))
            color: Theme.inkDim
            renderType: Theme.textRendering
            // Demo mode: names outside ~/Demo (FileThumb blurs pictures).
            layer.enabled: !Demo.reveals(cell.modelData.path)
            layer.effect: DemoBlur {}
        }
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
        color: Qt.alpha("#000000", 0.6)

        Glyph {
            anchors.centerIn: parent
            text: FileIcons.play
            size: Math.round(13 * cell.factor)
            color: "#ffffff"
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

    // The pick number, or an empty ring to click (over a picture: a dark
    // disc with a white ring in both modes).
    Rectangle {
        visible: !cell.modelData.dir
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Math.round(7 * cell.factor)
        width: Math.round(22 * cell.factor)
        height: width
        radius: width / 2
        color: cell.order > 0 ? Theme.accent : (thumb.hasImage ? Qt.alpha("#000000", 0.3) : Theme.fill)
        border.width: cell.order > 0 ? Math.max(1, Math.round(2 * cell.factor)) : Math.max(1, Math.round(1.5 * cell.factor))
        border.color: cell.order > 0 ? Theme.sheet : (thumb.hasImage ? Qt.alpha("#ffffff", 0.85) : Theme.inkDim)
        opacity: cell.order > 0 || mouse.containsMouse || cell.isCursor || cell.media ? 1 : 0

        Text {
            anchors.centerIn: parent
            visible: cell.order > 0
            text: cell.order
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(12 * cell.factor))
            font.weight: Font.Bold
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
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
