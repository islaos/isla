// The Wallpaper page's Playback group: whether the target's moving wallpaper plays and why not, Pause or Play by hand; the shaders' frame rate, or the videos' decoder and 30 fps cap; and Pause behind windows.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.settings
import "../services/wallpaper/words.js" as Words

// Shown with the picker's Shaders or Videos source (review/animated-
// wallpaper/ui and ui-1b). The first row reads WallpaperActivity for the
// target's first output with a moving wallpaper (every output for Both
// monitors): "Playing" with each output's rate (and, for a video, what
// decodes it), or the reason with when it plays again; its button holds
// or lets go by hand. Shaders: Frame rate (24, 30, 60, Display) and Speed
// (1x, 2x, 4x, 8x). Videos: Decoder (Automatic, Graphics card, Processor)
// and Limit to 30 fps. Pause behind windows (tiled windows filling the
// monitor, a maximized or a fullscreen window) is one setting for both.
// Keys: `focusIndex` 0 to 3, press(i) is Enter on it, adjust(i, dir) Left
// and Right on the frame rate, the speed or the decoder.
Group {
    id: group

    property string target: ""
    property int focusIndex: -1
    // The Videos source's rows instead of the shaders'.
    property bool videos: false

    readonly property var names: Wallpaper.targets(target).filter(o => !!Wallpaper.motionFor(o))
    readonly property bool any: names.length > 0
    // A paused output's reason wins over a playing one's (Both monitors
    // with one held by hand reads "Paused", never "Playing").
    readonly property string reason: names.map(o => WallpaperActivity.reason(o)).find(r => r !== "") ?? ""
    // Play while any targeted output is held by hand.
    readonly property bool held: names.some(o => !!WallpaperActivity.held[o])
    readonly property var rates: names.filter(o => (Wallpaper.layers[o]?.fps ?? 0) > 0).map(o => [o, Wallpaper.layers[o].fps])
    // What decodes the target's video ("gpu", "cpu"), "" before it plays.
    readonly property string part: names.map(o => Wallpaper.layers[o]?.part ?? "").find(p => p !== "") ?? ""
    readonly property bool unlimited: names.some(o => !!Wallpaper.layers[o]?.unlimited)
    // Why the target's video cannot play ({error, limit}), null when it can.
    readonly property var broken: names.map(o => Videos.broken[Wallpaper.motionFor(o)?.source ?? ""]).find(b => !!b) ?? null
    readonly property var failure: broken ? Words.failure(broken.error, broken.limit) : null
    readonly property int behindIndex: 3

    function press(i) {
        if (i === 0) {
            if (any)
                WallpaperActivity.hold(!held, target);
        } else if (i === behindIndex) {
            behind.flip();
        } else if (!videos) {
            (i === 1 ? rate : speed).move(1);
        } else if (i === 1) {
            decoder.move(1);
        } else {
            cap.flip();
        }
    }

    function adjust(i, dir) {
        if (i !== 1 && (videos || i !== 2))
            return false;
        (videos ? decoder : i === 1 ? rate : speed).move(dir);
        return true;
    }

    ChoiceRow {
        glyph: group.failure ? Theme.glyph.fileAlert : !group.any ? Theme.glyph.image : group.reason === "" ? Theme.glyph.play : Theme.glyph.pause
        title: group.failure ? group.failure[0] : group.any ? Words.title(group.reason) : qsTrId("wallpaper.playbackGroup.aStillWallpaper")
        sub: group.failure ? group.failure[1] : group.any ? Words.sub(group.reason, group.rates, group.videos ? group.part : "", group.unlimited) : group.videos ? qsTrId("wallpaper.playbackGroup.pickAVideoToSet") : qsTrId("wallpaper.playbackGroup.pickAShaderToSet")

        PillButton {
            small: true
            text: group.held ? qsTrId("wallpaper.playbackGroup.play") : qsTrId("wallpaper.playbackGroup.pause")
            glyph: group.held ? Theme.glyph.play : Theme.glyph.pause
            available: group.any
            focused: group.focusIndex === 0
            onClicked: group.press(0)
        }
    }

    ChoiceRow {
        visible: !group.videos
        glyph: Theme.glyph.wave
        title: qsTrId("wallpaper.playbackGroup.frameRate")
        nixKey: "wallpaperShaderRate" // i18n: not text
        sub: qsTrId("wallpaper.playbackGroup.theHigherTheMorePower")

        Segmented {
            id: rate

            label: qsTrId("wallpaper.playbackGroup.frameRate")
            focused: group.focusIndex === 1 && !group.videos
            options: [[24, "24"], [30, "30"], [60, "60"], ["display", qsTrId("wallpaper.playbackGroup.display")]]
            current: Wallpaper.shaderRate
            onPicked: value => Wallpaper.setShaderRate(value)
        }
    }

    ChoiceRow {
        visible: !group.videos
        glyph: Theme.glyph.motionPlay
        title: qsTrId("wallpaper.playbackGroup.speed")
        nixKey: "wallpaperShaderSpeed" // i18n: not text
        sub: qsTrId("wallpaper.playbackGroup.howFastTheShadersMove")

        Segmented {
            id: speed

            label: qsTrId("wallpaper.playbackGroup.speed")
            focused: group.focusIndex === 2 && !group.videos
            options: [[1, "1x"], [2, "2x"], [4, "4x"], [8, "8x"]]
            current: Wallpaper.shaderSpeed
            onPicked: value => Wallpaper.setShaderSpeed(value)
        }
    }

    ChoiceRow {
        visible: group.videos
        glyph: Theme.glyph.movieCog
        title: qsTrId("wallpaper.playbackGroup.decoder")
        nixKey: "wallpaperVideoDecoder" // i18n: not text
        sub: Words.decoder(Videos.decoder, group.part)

        Segmented {
            id: decoder

            label: qsTrId("wallpaper.playbackGroup.decoder")
            focused: group.focusIndex === 1 && group.videos
            options: [["auto", qsTrId("wallpaper.playbackGroup.automatic")], ["gpu", qsTrId("wallpaper.playbackGroup.graphicsCard")], ["cpu", qsTrId("wallpaper.playbackGroup.processor")]]
            current: Videos.decoder
            onPicked: value => Videos.setDecoder(value)
        }
    }

    SwitchRow {
        id: cap

        visible: group.videos
        glyph: Theme.glyph.wave
        title: qsTrId("wallpaper.playbackGroup.limitTo30Fps")
        nixKey: "wallpaperVideoCap" // i18n: not text
        sub: qsTrId("wallpaper.playbackGroup.60FpsVideosPlayAt")
        checked: Videos.cap30
        focused: group.focusIndex === 2 && group.videos
        onToggled: value => Videos.setCap30(value)
    }

    SwitchRow {
        id: behind

        glyph: Theme.glyph.windowMaximize
        title: qsTrId("wallpaper.playbackGroup.pauseBehindWindows")
        nixKey: "wallpaperPauseBehindWindows" // i18n: not text
        sub: qsTrId("wallpaper.playbackGroup.windowsFillingTheMonitorMaximized")
        checked: IslaState.saved.wallpaperPauseBehindWindows
        focused: group.focusIndex === group.behindIndex
        onToggled: value => Wallpaper.setPauseBehindWindows(value)
    }
}
