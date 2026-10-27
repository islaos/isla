pragma ComponentBehavior: Bound

// The Wallpaper page's picker: Images, Shaders, Videos or Workshop, the monitors it sets, the local search, the grid, the Playback group, and Previous, Next, Random and Browse Wallhaven or Browse Workshop.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.services.workshop
import qs.settings
import qs.ui
import qs.wallpaper.picker
import qs.wallpaper.shader
import qs.wallpaper.video

// HANDOFF "Slice 9": the label ("~/Pictures/wallpapers, 14 images", 12
// bold dim) with Both monitors and each output on the right; the grid
// (PickerGrid); the small quiet buttons, 8 apart. Browse Wallhaven works
// whoever draws the wallpaper; the other three only while Isla does and
// the folder has images. With Isla.Wallpaper loaded and Isla's wallpaper
// on, the source switch (Images, Shaders, and Videos and Workshop with
// the player installed) leads the first row and the label moves under it
// (review/animated-wallpaper/ui, ui-1b and ui-2, direction A). The
// Workshop source lists Wallpaper Engine's subscribed items
// (WorkshopSource): the videos play like the folder's, the rest stay
// greyed with why, and Browse Workshop opens the Workshop page. The
// search at the label row's right filters the grid shown by name, title
// and tag. Keys: the source, the targets, the search, the tiles, the
// Playback group and the buttons that work (`focusStop` names the focused
// stop, "source", "target", "find", "tile:i", "play:i" or "button:i", i
// counting `buttons`).
Reveal {
    id: picker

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
    // "images", "shaders", "videos" or "workshop"; it opens on what the
    // first output shows.
    property string kind: {
        const motion = Wallpaper.motionFor(Wallpaper.outputs[0]);
        if (motion?.kind === "shader" && canShade)
            return "shaders";
        if (motion?.kind === "video" && canPlay)
            return WorkshopSource.owns(motion.source) ? "workshop" : "videos";
        return "images";
    }
    // A Features row asked for a source (Wallpaper.startKind): taken once.
    Component.onCompleted: {
        const asked = Wallpaper.startKind;
        Wallpaper.startKind = "";
        if (asked === "shaders" && canShade || asked === "videos" && canPlay)
            kind = asked;
    }
    readonly property bool shading: canShade && kind === "shaders"
    readonly property bool playingVideos: canPlay && kind === "videos"
    readonly property bool workshop: canPlay && kind === "workshop"
    readonly property bool moving: shading || playingVideos || workshop
    readonly property var images: Wallpaper.images
    readonly property var videos: Wallpaper.videos
    readonly property var all: shading ? Shaders.list : playingVideos ? videos : workshop ? WorkshopSource.items : images
    readonly property string query: find.query
    // The tiles shown: those of `all` the search matches.
    readonly property int count: grid.count
    readonly property real tileWidth: Math.floor((picker.width - 16) / 3)
    readonly property string current: Wallpaper.pathFor(target || Wallpaper.outputs[0])
    readonly property string currentMotion: canShade || canPlay ? (Wallpaper.motionFor(target || Wallpaper.outputs[0])?.source ?? "") : ""
    // The moving sources Previous, Next and Random step through.
    readonly property var steps: shading ? Shaders.list.map(s => "shader:" + s.name) : playingVideos ? videos.map(v => v.path) : WorkshopSource.playable.map(i => i.path)
    // The buttons that work now, by their place: Previous, Next, Random,
    // then Browse Wallhaven (images) or Browse Workshop.
    readonly property var buttons: moving ? (steps.length > 0 ? [0, 1, 2] : []).concat(workshop ? [3] : []) : owner && images.length > 0 ? [0, 1, 2, 3] : [3]
    readonly property alias playback: play
    readonly property alias findField: find
    readonly property string label: {
        const noun = shading ? "shader" : playingVideos ? "video" : workshop ? "item" : "image";
        const n = all.length;
        const count = query !== "" ? picker.count + " of " + n + " " + noun + "s" : n === 1 ? "1 " + noun : n + " " + noun + "s";
        if (shading)
            return count + ", drawn on the GPU";
        if (workshop)
            return "Steam Workshop" + (WorkshopSource.loaded && n > 0 ? ", " + count : "");
        return Wallpaper.dirLabel + ", " + count;
    }

    // Browse Wallhaven ("wallhaven") or Browse Workshop ("workshop").
    signal browse(string page)

    function stepTarget(dir) {
        targets.move(dir);
    }

    function stepSource(dir) {
        source.move(dir);
    }

    function reveal(i) {
        grid.positionViewAtIndex(i, GridView.Contain);
    }

    // Tile `i` of the grid shown.
    function pick(i) {
        const entry = grid.entry(i);
        if (!entry)
            return;
        if (shading)
            Wallpaper.setMotion("shader:" + entry.name, target);
        else if (playingVideos || (workshop && entry.playable))
            Wallpaper.setMotion(entry.path, target);
        else if (!workshop)
            Wallpaper.set(entry.path, target);
    }

    // Previous, Next, Random, or the Browse button (0 to 3).
    function press(button) {
        if (button === 3)
            browse(workshop ? "workshop" : "wallhaven");
        else if (moving)
            Wallpaper.stepAmong(steps, target, [-1, 1, 0][button]);
        else if (button === 0)
            Wallpaper.previous(target);
        else if (button === 1)
            Wallpaper.next(target);
        else
            Wallpaper.random(target);
    }

    width: parent ? parent.width : 0
    height: column.implicitHeight
    fromScale: 0.96

    Binding {
        target: WorkshopSource
        property: "pickerShown"
        value: picker.shown && picker.workshop
    }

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
                options: [["images", "Images"]].concat(picker.canShade ? [["shaders", "Shaders"]] : [], picker.canPlay ? [["videos", "Videos"], ["workshop", "Workshop"]] : [])
                current: picker.kind
                onPicked: value => picker.kind = value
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

        Item {
            width: parent.width
            height: find.height

            Text {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: find.x - 12 - x
                elide: Text.ElideRight
                text: picker.label
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.inkDim
                renderType: Theme.textRendering
            }

            FindField {
                id: find

                anchors.right: parent.right
                focused: picker.focusStop === "find"
            }
        }

        WorkshopNote {
            visible: picker.workshop && height > 0
        }

        PickerGrid {
            id: grid

            all: picker.all
            query: picker.query
            kind: picker.shading ? "shaders" : picker.playingVideos ? "videos" : picker.workshop ? "workshop" : "images"
            tileWidth: picker.tileWidth
            tileHeight: Math.round(picker.tileWidth * 9 / 16)
            current: picker.current
            currentMotion: picker.currentMotion
            owner: picker.owner
            focusIndex: picker.focusStop.startsWith("tile:") ? Number(picker.focusStop.slice(5)) : -1
            onPicked: index => picker.pick(index)
        }

        Text {
            x: 12
            width: parent.width - 24
            visible: text !== ""
            topPadding: 8
            wrapMode: Text.WordWrap
            lineHeight: 1.5
            textFormat: Text.PlainText
            text: !picker.owner ? "Isla's wallpaper is off, so a pick changes nothing. Turn it on with modules.isla.wallpaper.enable." : picker.all.length > 0 && picker.count === 0 ? "Nothing here matches \u201c" + picker.query + "\u201d." : picker.workshop || picker.shading || picker.all.length > 0 ? "" : picker.playingVideos ? "Put videos (mp4, webm, mkv) in " + Wallpaper.dirLabel + " to choose them here." : "Put images in " + Wallpaper.dirLabel + " to choose them here."
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        PlaybackGroup {
            id: play

            visible: picker.moving
            shown: picker.shown && picker.moving
            videos: picker.playingVideos || picker.workshop
            target: picker.target
            focusIndex: picker.focusStop.startsWith("play:") ? Number(picker.focusStop.slice(5)) : -1
        }

        Row {
            spacing: 8

            Repeater {
                model: [["Previous", Theme.glyph.back], ["Next", Theme.glyph.forward], ["Random", Theme.glyph.shuffle], picker.workshop ? ["Browse Workshop", Theme.glyph.steam] : ["Browse Wallhaven", Theme.glyph.imageSearch]]

                delegate: PillButton {
                    required property var modelData
                    required property int index

                    small: true
                    visible: index < 3 || !picker.moving || picker.workshop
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
