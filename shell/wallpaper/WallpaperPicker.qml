pragma ComponentBehavior: Bound

// The Wallpaper page's picker: Images, Shaders, Videos or Workshop, the monitors it sets, the local search, the grid, the Playback group, and Previous, Next, Random and Browse Wallhaven or Browse Workshop.
import QtQuick
import qs.services.state
import qs.services.wallpaper
import qs.services.workshop
import qs.settings
import qs.wallpaper.picker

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
PickerState {
    id: picker

    playback: play
    findField: find
    gridView: grid
    sourceSwitch: source
    targetSwitch: targets
    query: find.query
    count: grid.count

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
                label: qsTrId("wallpaper.wallpaperPicker.wallpapers")
                focused: picker.focusStop === "source"
                options: [["images", qsTrId("wallpaper.wallpaperPicker.images")]].concat(picker.canShade ? [["shaders", qsTrId("wallpaper.wallpaperPicker.shaders")]] : [], picker.canPlay ? [["videos", qsTrId("wallpaper.wallpaperPicker.videos")], ["workshop", qsTrId("wallpaper.wallpaperPicker.workshop")]] : [])
                current: picker.kind
                onPicked: value => picker.kind = value
            }

            Segmented {
                id: targets

                anchors.right: parent.right
                label: qsTrId("wallpaper.wallpaperPicker.monitors")
                available: picker.owner
                focused: picker.focusStop === "target"
                options: [["", Wallpaper.outputs.length === 2 ? qsTrId("wallpaper.wallpaperPicker.bothMonitors") : qsTrId("wallpaper.wallpaperPicker.allMonitors")]].concat(Wallpaper.outputs.map(n => [n, n]))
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

        PickerNote {
            picker: picker
        }

        PlaybackGroup {
            id: play

            visible: picker.moving
            shown: picker.shown && picker.moving
            videos: picker.playingVideos || picker.workshop
            target: picker.target
            focusIndex: picker.focusStop.startsWith("play:") ? Number(picker.focusStop.slice(5)) : -1
        }

        PickerButtons {
            picker: picker
        }
    }
}
