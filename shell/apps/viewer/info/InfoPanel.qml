// Isla Viewer's Info beside the well: the file's name, type, size, a picture's dimensions and format or a video's length, picture and sound, when it changed and its folder, with Show in Isla Files and Copy path at the foot.
import QtQuick
import qs.apps.files
import qs.apps.viewer
import qs.apps.viewer.parts
import qs.services.state
import "../media.js" as Media

// The mock's `.info`: a `raised` group 320 wide, radius 22, padding 16;
// its head "Info" 15 bold with Close (32 tall); facts 12 apart, short
// ones in pairs. The facts come from the folder's listing (or `stat`)
// and from the player's Ready (dimensions, codec, length, frame rate,
// sound); nothing is computed for them. The name wraps: Info is the one
// place to read it whole. It stays open from file to file until closed.
Rectangle {
    id: info

    required property var frame
    readonly property var entry: Viewer.entry
    readonly property var media: Viewer.video ? frame.video : frame.picture
    readonly property bool ready: media !== null && media.status === "ready"
    readonly property real half: (width - 32 - 12) / 2

    function pictureFormat() {
        if (!ready || Viewer.video)
            return "";
        return media.animated ? media.codec + ", animated" : media.codec;
    }

    function videoLine() {
        if (!ready || !Viewer.video)
            return "";
        const fps = media.fps > 0 ? ", " + Math.round(media.fps * 100) / 100 + " fps" : "";
        return media.codec + ", " + media.videoWidth + " \u00d7 " + media.videoHeight + fps;
    }

    radius: 22
    color: Theme.raised

    Accessible.role: Accessible.Pane
    Accessible.name: "Info"

    Item {
        id: head

        x: 16
        y: 16
        width: parent.width - 32
        height: 32

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Info"
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        ViewerButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            glyph: Theme.glyph.close
            quiet: true
            tipTitle: "Close Info"
            tipKey: "I"
            tips: info.frame.tips
            onClicked: info.frame.infoOpen = false
        }
    }

    Column {
        x: 16
        y: head.y + head.height + 16
        width: parent.width - 32
        spacing: 12

        InfoFact {
            width: parent.width
            label: "Name"
            value: info.entry?.name ?? ""
        }
        Row {
            spacing: 12

            InfoFact {
                width: info.half
                label: "Type"
                value: info.entry ? Media.typeLabel(info.entry) : ""
            }
            InfoFact {
                width: info.half
                label: "Size"
                value: info.entry && info.entry.size >= 0 ? Files.formatSize(info.entry.size) : ""
            }
        }
        Row {
            visible: !Viewer.video
            spacing: 12

            InfoFact {
                width: info.half
                label: "Dimensions"
                value: info.ready && !Viewer.video ? info.media.imageWidth + " \u00d7 " + info.media.imageHeight : ""
            }
            InfoFact {
                width: info.half
                label: "Format"
                value: info.pictureFormat()
            }
        }
        InfoFact {
            width: parent.width
            label: "Duration"
            value: info.ready && Viewer.video && info.media.durationMs > 0 ? Media.clock(info.media.durationMs) : ""
        }
        InfoFact {
            width: parent.width
            label: "Video"
            value: info.videoLine()
        }
        InfoFact {
            width: parent.width
            label: "Sound"
            value: info.ready && Viewer.video ? (info.media.hasAudio ? "Plays through Isla" : "None") : ""
        }
        InfoFact {
            width: parent.width
            label: "Modified"
            value: info.entry && info.entry.mtime > 0 ? Qt.locale().toString(new Date(info.entry.mtime * 1000), "d MMM yyyy, HH:mm") : ""
        }
        InfoFact {
            width: parent.width
            label: "Folder"
            value: Files.tilde(Viewer.folder)
        }
    }

    Flow {
        x: 16
        y: parent.height - height - 16
        width: parent.width - 32
        spacing: 8

        TextButton {
            glyph: Theme.glyph.folder
            text: "Show in Isla Files"
            onClicked: Viewer.showInFiles()
        }
        TextButton {
            glyph: Theme.glyph.link
            text: "Copy path"
            onClicked: Viewer.copyPath()
        }
    }
}
