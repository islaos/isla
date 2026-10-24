pragma ComponentBehavior: Bound

// The Wallpaper page's picker: the folder and the monitors it sets, the grid of wallpapers, and Previous, Next, Random and Browse Wallhaven.
import QtQuick
import Quickshell
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.settings
import qs.ui

// HANDOFF "Slice 9": the label ("~/Pictures/wallpapers, 14 images", 12
// bold dim) with Both monitors and each output on the right; the grid, 3
// columns 8 apart, two rows tall, scrolling past them (GridView: only the
// tiles in view exist and ask for thumbnails); the small quiet buttons, 8
// apart. Browse Wallhaven (`browse`) works whoever draws the wallpaper; the
// other three only while Isla does and the folder has images. An empty
// folder says what to do; while Isla's wallpaper is off the picks are off
// and a line says why. Keys: the targets, then the tiles, then the
// buttons that work (`focusStop` names the focused stop, "target",
// "tile:i" or "button:i", i counting `buttons`).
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
    readonly property var images: Wallpaper.images
    readonly property real tileWidth: Math.floor((picker.width - 16) / 3)
    readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
    // The image the target shows (the first output's for "every").
    readonly property string current: Wallpaper.pathFor(target || Wallpaper.outputs[0])
    // The buttons that work now, by their place: Previous, Next, Random, Browse Wallhaven.
    readonly property var buttons: owner && images.length > 0 ? [0, 1, 2, 3] : [3]

    signal browse

    function stepTarget(dir) {
        targets.move(dir);
    }

    // Brings tile `i` into the grid's view.
    function reveal(i) {
        grid.positionViewAtIndex(i, GridView.Contain);
    }

    // Previous, Next, Random or Browse Wallhaven (0 to 3).
    function press(button) {
        if (button === 0)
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

            Text {
                anchors.verticalCenter: parent.verticalCenter
                x: 4
                width: targets.x - 12 - x
                elide: Text.ElideRight
                text: Wallpaper.dirLabel + ", " + (picker.images.length === 1 ? "1 image" : picker.images.length + " images")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: Theme.inkDim
                renderType: Theme.textRendering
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

        GridView {
            id: grid

            width: parent.width + 8
            height: Math.min(Math.ceil(count / 3), 2) * cellHeight - 8
            visible: count > 0
            cellWidth: picker.tileWidth + 8
            cellHeight: picker.tileHeight + 8
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            model: picker.images

            delegate: Item {
                id: cell

                required property var modelData
                required property int index

                width: grid.cellWidth
                height: grid.cellHeight

                WallpaperTile {
                    width: picker.tileWidth
                    height: picker.tileHeight
                    image: cell.modelData
                    selected: picker.owner && cell.modelData.path === picker.current
                    focused: picker.focusStop === "tile:" + cell.index
                    available: picker.owner
                    onPicked: Wallpaper.set(cell.modelData.path, picker.target)
                }
            }
        }

        Text {
            x: 12
            width: parent.width - 24
            visible: picker.images.length === 0 || !picker.owner
            topPadding: 8
            wrapMode: Text.WordWrap
            lineHeight: 1.5
            text: !picker.owner ? "Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable." : "Put images in " + Wallpaper.dirLabel + " to choose them here."
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Row {
            spacing: 8

            Repeater {
                model: [["Previous", Theme.glyph.back], ["Next", Theme.glyph.forward], ["Random", Theme.glyph.shuffle], ["Browse Wallhaven", Theme.glyph.imageSearch]]

                delegate: PillButton {
                    required property var modelData
                    required property int index

                    small: true
                    text: modelData[0]
                    glyph: modelData[1]
                    available: picker.buttons.includes(index)
                    focused: picker.focusStop === "button:" + picker.buttons.indexOf(index)
                    onClicked: picker.press(index)
                }
            }
        }
    }
}
