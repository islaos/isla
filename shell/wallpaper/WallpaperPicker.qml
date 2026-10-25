pragma ComponentBehavior: Bound

// The Wallpaper page's picker: Images or Shaders, the monitors it sets, the grid of wallpapers or shaders, the Playback group, and Previous, Next, Random and Browse Wallhaven.
import QtQuick
import Quickshell
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.settings
import qs.ui
import qs.wallpaper.shader

// HANDOFF "Slice 9": the label ("~/Pictures/wallpapers, 14 images", 12
// bold dim) with Both monitors and each output on the right; the grid, 3
// columns 8 apart, two rows tall, scrolling past them (GridView: only the
// tiles in view exist and ask for thumbnails); the small quiet buttons, 8
// apart. Browse Wallhaven (`browse`) works whoever draws the wallpaper; the
// other three only while Isla does and the folder has images. An empty
// folder says what to do; while Isla's wallpaper is off the picks are off
// and a line says why. With Isla.Wallpaper loaded and Isla's wallpaper
// on, the source switch (Images, Shaders) leads the first row and the
// label moves under it (review/animated-wallpaper/ui, direction A); the
// Shaders source shows the built-in shaders, the Playback group under
// them, and Previous, Next and Random step through the shaders. Keys: the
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
    // "images" or "shaders"; it opens on what the target shows.
    property string kind: canShade && Wallpaper.motionFor(Wallpaper.outputs[0]) ? "shaders" : "images"
    readonly property bool shading: canShade && kind === "shaders"
    readonly property var images: Wallpaper.images
    readonly property var model: shading ? Shaders.list : images
    readonly property real tileWidth: Math.floor((picker.width - 16) / 3)
    readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
    // What the target shows (the first output's for "every"): the image,
    // or the shader's source.
    readonly property string current: Wallpaper.pathFor(target || Wallpaper.outputs[0])
    // Without Isla.Wallpaper a saved shader is not drawn: the still is.
    readonly property string currentMotion: canShade ? (Wallpaper.motionFor(target || Wallpaper.outputs[0])?.source ?? "") : ""
    // The buttons that work now, by their place: Previous, Next, Random, Browse Wallhaven.
    readonly property var buttons: shading ? [0, 1, 2] : owner && images.length > 0 ? [0, 1, 2, 3] : [3]
    readonly property alias playback: play
    readonly property string folderLine: Wallpaper.dirLabel + ", " + (images.length === 1 ? "1 image" : images.length + " images")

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
        else
            Wallpaper.set(images[i].path, target);
    }

    // Previous, Next, Random or Browse Wallhaven (0 to 3).
    function press(button) {
        if (shading)
            Wallpaper.stepShader(target, [-1, 1, 0][button]);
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
                visible: picker.canShade
                label: "Wallpapers"
                focused: picker.focusStop === "source"
                options: [["images", "Images"], ["shaders", "Shaders"]]
                current: picker.kind
                onPicked: value => picker.kind = value
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                x: 4
                width: targets.x - 12 - x
                visible: !picker.canShade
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
            visible: picker.canShade
            text: picker.shading ? Shaders.list.length + " shaders, drawn on the GPU" : picker.folderLine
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
                    sourceComponent: picker.shading ? shaderTile : imageTile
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
            }
        }

        Text {
            x: 12
            width: parent.width - 24
            visible: !picker.shading && (picker.images.length === 0 || !picker.owner)
            topPadding: 8
            wrapMode: Text.WordWrap
            lineHeight: 1.5
            text: !picker.owner ? "Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable." : "Put images in " + Wallpaper.dirLabel + " to choose them here."
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        PlaybackGroup {
            id: play

            visible: picker.shading
            shown: picker.shown && picker.shading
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
                    visible: !picker.shading || index < 3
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
