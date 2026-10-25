pragma ComponentBehavior: Bound

// The Wallpaper page's picker: Images, Shaders or Videos, the monitors it sets, the grid, the Playback group, and Previous, Next, Random and Browse Wallhaven.
import QtQuick
import Quickshell
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.settings
import qs.ui
import qs.wallpaper.shader
import qs.wallpaper.video

// HANDOFF "Slice 9": the label ("~/Pictures/wallpapers, 14 images", 12
// bold dim) with Both monitors and each output on the right; the grid, 3
// columns 8 apart, two rows tall, scrolling past them (GridView: only the
// tiles in view exist and ask for thumbnails); the small quiet buttons, 8
// apart. Browse Wallhaven (`browse`) works whoever draws the wallpaper; the
// other three only while Isla does and the folder has images. An empty
// folder says what to do; while Isla's wallpaper is off the picks are off
// and a line says why. With Isla.Wallpaper loaded and Isla's wallpaper
// on, the source switch (Images, Shaders, and Videos with the player
// installed) leads the first row and the label moves under it
// (review/animated-wallpaper/ui and ui-1b, direction A); the Shaders and
// Videos sources show the shaders or the folder's videos, the Playback
// group under them, and Previous, Next and Random step through them. Keys: the
// source, the targets, then the tiles, the Playback group and the
// buttons that work (`focusStop` names the focused stop, "source",
// "target", "tile:i", "play:i" or "button:i", i counting `buttons`).
Reveal {
    id: picker

    // "" for every output, else one output's name; back to "" when that
    // output goes away (unplugged), so picks never aim at a missing one.
    property string target: ""
    property string focusStop: ""
    readonly property var outputs: Wallpaper.outputs

    onOutputsChanged: {
        if (target !== "" && !outputs.includes(target))
            target = "";
    }

    readonly property bool owner: Wallpaper.enabled
    readonly property bool canShade: owner && ShaderKit.ok
    readonly property bool canPlay: owner && VideoKit.ok
    // "images", "shaders" or "videos"; it opens on what the first output
    // shows.
    property string kind: {
        const kind = Wallpaper.motionFor(Wallpaper.outputs[0])?.kind;
        return kind === "shader" && canShade ? "shaders" : kind === "video" && canPlay ? "videos" : "images";
    }
    readonly property bool shading: canShade && kind === "shaders"
    readonly property bool playingVideos: canPlay && kind === "videos"
    // A moving source: the Playback group and stepping through it.
    readonly property bool moving: shading || playingVideos
    readonly property var images: Wallpaper.images
    readonly property var videos: Wallpaper.videos
    readonly property var model: shading ? Shaders.list : playingVideos ? videos : images
    readonly property real tileWidth: Math.floor((picker.width - 16) / 3)
    readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
    // What the target shows (the first output's for "every"): the image,
    // or the shader's source.
    readonly property string current: Wallpaper.pathFor(target || Wallpaper.outputs[0])
    // Without Isla.Wallpaper a saved moving wallpaper is not drawn: the
    // still is.
    readonly property string currentMotion: canShade || canPlay ? (Wallpaper.motionFor(target || Wallpaper.outputs[0])?.source ?? "") : ""
    // The buttons that work now, by their place: Previous, Next, Random, Browse Wallhaven.
    readonly property var buttons: shading ? [0, 1, 2] : playingVideos ? (videos.length > 0 ? [0, 1, 2] : []) : owner && images.length > 0 ? [0, 1, 2, 3] : [3]
    readonly property alias playback: play
    readonly property string folderLine: Wallpaper.dirLabel + ", " + (images.length === 1 ? "1 image" : images.length + " images")
    readonly property string videoLine: Wallpaper.dirLabel + ", " + (videos.length === 1 ? "1 video" : videos.length + " videos")

    signal browse

    function stepTarget(dir) {
        targets.move(dir);
    }

    function stepSource(dir) {
        source.move(dir);
    }

    // Brings tile `i` into the grid's view.
    function reveal(i) {
        grid.positionViewAtIndex(i, GridView.Contain);
    }

    // Tile `i` of the grid shown.
    function pick(i) {
        if (shading)
            Wallpaper.setMotion("shader:" + Shaders.list[i].name, target);
        else if (playingVideos)
            Wallpaper.setMotion(videos[i].path, target);
        else
            Wallpaper.set(images[i].path, target);
    }

    // Previous, Next, Random or Browse Wallhaven (0 to 3).
    function press(button) {
        if (shading)
            Wallpaper.stepShader(target, [-1, 1, 0][button]);
        else if (playingVideos)
            Wallpaper.stepVideo(target, [-1, 1, 0][button]);
        else if (button === 0)
            Wallpaper.previous(target);
        else if (button === 1)
            Wallpaper.next(target);
        else if (button === 2)
            Wallpaper.random(target);
        else
            browse();
    }

    width: parent ? parent.width : 0
    height: column.implicitHeight
    fromScale: 0.96

    Column {
        id: column

        width: picker.width
        spacing: 12

        Item {
            width: parent.width
            height: targets.height

            Segmented {
                id: source

                anchors.verticalCenter: parent.verticalCenter
                visible: picker.canShade || picker.canPlay
                label: "Wallpapers"
                focused: picker.focusStop === "source"
                options: [["images", "Images"]].concat(picker.canShade ? [["shaders", "Shaders"]] : [], picker.canPlay ? [["videos", "Videos"]] : [])
                current: picker.kind
                onPicked: value => picker.kind = value
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: 4
                width: targets.x - 12 - x
                visible: !source.visible
                text: picker.folderLine
            }

            Segmented {
                id: targets

                anchors.right: parent.right
                label: "Monitors"
                available: picker.owner
                focused: picker.focusStop === "target"
                options: [["", Wallpaper.outputs.length === 2 ? "Both monitors" : "All monitors"]].concat(Wallpaper.outputs.map(n => [n, n]))
                current: picker.target
                onPicked: value => picker.target = value
            }
        }

        Label {
            x: 4
            width: parent.width - 8
            visible: source.visible
            text: picker.shading ? Shaders.list.length + " shaders, drawn on the GPU" : picker.playingVideos ? picker.videoLine : picker.folderLine
        }

        GridView {
            id: grid

            width: parent.width + 8
            height: Math.min(Math.ceil(count / 3), 2) * cellHeight - 8
            visible: count > 0
            cellWidth: picker.tileWidth + 8
            cellHeight: picker.tileHeight + 8
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            model: picker.model

            delegate: Item {
                id: cell

                required property var modelData
                required property int index

                width: grid.cellWidth
                height: grid.cellHeight

                Loader {
                    width: picker.tileWidth
                    height: picker.tileHeight
                    sourceComponent: picker.shading ? shaderTile : picker.playingVideos ? videoTile : imageTile
                }

                Component {
                    id: imageTile

                    WallpaperTile {
                        image: cell.modelData
                        selected: picker.owner && picker.currentMotion === "" && cell.modelData.path === picker.current
                        focused: picker.focusStop === "tile:" + cell.index
                        available: picker.owner
                        onPicked: picker.pick(cell.index)
                    }
                }

                Component {
                    id: shaderTile

                    ShaderTile {
                        shader: cell.modelData
                        selected: picker.currentMotion === "shader:" + cell.modelData.name
                        focused: picker.focusStop === "tile:" + cell.index
                        onPicked: picker.pick(cell.index)
                    }
                }

                Component {
                    id: videoTile

                    VideoTile {
                        video: cell.modelData
                        selected: picker.currentMotion === cell.modelData.path
                        focused: picker.focusStop === "tile:" + cell.index
                        onPicked: picker.pick(cell.index)
                    }
                }
            }
        }

        Text {
            x: 12
            width: parent.width - 24
            visible: !picker.owner || (picker.playingVideos ? picker.videos.length === 0 : !picker.shading && picker.images.length === 0)
            topPadding: 8
            wrapMode: Text.WordWrap
            lineHeight: 1.5
            text: !picker.owner ? "Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable." : picker.playingVideos ? "Put videos (mp4, webm, mkv) in " + Wallpaper.dirLabel + " to choose them here." : "Put images in " + Wallpaper.dirLabel + " to choose them here."
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        PlaybackGroup {
            id: play

            visible: picker.moving
            shown: picker.shown && picker.moving
            videos: picker.playingVideos
            target: picker.target
            focusIndex: picker.focusStop.startsWith("play:") ? Number(picker.focusStop.slice(5)) : -1
        }

        Row {
            spacing: 8

            Repeater {
                model: [["Previous", Theme.glyph.back], ["Next", Theme.glyph.forward], ["Random", Theme.glyph.shuffle], ["Browse Wallhaven", Theme.glyph.imageSearch]]

                delegate: PillButton {
                    required property var modelData
                    required property int index

                    small: true
                    visible: !picker.moving || index < 3
                    text: modelData[0]
                    glyph: modelData[1]
                    available: picker.buttons.includes(index)
                    focused: picker.focusStop === "button:" + picker.buttons.indexOf(index)
                    onClicked: picker.press(index)
                }
            }
        }
    }

    // The label's look: 12 bold dim, one line.
    component Label: Text {
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
