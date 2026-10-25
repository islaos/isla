// The Wallpaper page's Playback group: whether the target's shader plays and why not, Pause or Play by hand, the shaders' frame rate and Pause behind windows.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.state
import qs.services.wallpaper
import qs.settings
import "../../services/wallpaper/words.js" as Words

// Shown with the picker's Shaders source (decision: review/animated-
// wallpaper/ui). The first row reads WallpaperActivity for the target's
// first output with a shader (every output for Both monitors): "Playing"
// with each output's rate, or the reason with when it plays again; its
// button holds or lets go by hand. Frame rate (24, 30, 60, Display) and
// Pause behind windows (tiled windows filling the monitor, a maximized or
// a fullscreen window) are one setting each for every shader. Keys:
// `focusIndex` 0 to 2, press(i) is Enter on it, adjust(i, dir) Left and
// Right on the frame rate.
Group {
    id: group

    property string target: ""
    property int focusIndex: -1

    readonly property var names: Wallpaper.targets(target).filter(o => !!Wallpaper.motionFor(o))
    readonly property bool any: names.length > 0
    // A paused output's reason wins over a playing one's (Both monitors
    // with one held by hand reads "Paused", never "Playing").
    readonly property string reason: names.map(o => WallpaperActivity.reason(o)).find(r => r !== "") ?? ""
    // Play while any targeted output is held by hand.
    readonly property bool held: names.some(o => !!WallpaperActivity.held[o])
    readonly property var rates: names.filter(o => (Wallpaper.layers[o]?.fps ?? 0) > 0).map(o => [o, Wallpaper.layers[o].fps])

    function press(i) {
        if (i === 0) {
            if (any)
                WallpaperActivity.hold(!held, target);
        }
        else if (i === 1)
            rate.move(1);
        else
            behind.flip();
    }

    function adjust(i, dir) {
        if (i !== 1)
            return false;
        rate.move(dir);
        return true;
    }

    ChoiceRow {
        glyph: !group.any ? Theme.glyph.image : group.reason === "" ? Theme.glyph.play : Theme.glyph.pause
        title: group.any ? Words.title(group.reason) : "A still wallpaper"
        sub: group.any ? Words.sub(group.reason, group.rates) : "Pick a shader to set it"

        PillButton {
            small: true
            text: group.held ? "Play" : "Pause"
            glyph: group.held ? Theme.glyph.play : Theme.glyph.pause
            available: group.any
            focused: group.focusIndex === 0
            onClicked: group.press(0)
        }
    }

    ChoiceRow {
        glyph: Theme.glyph.wave
        title: "Frame rate"
        sub: "The higher, the more power it uses"

        Segmented {
            id: rate

            label: "Frame rate"
            focused: group.focusIndex === 1
            options: [[24, "24"], [30, "30"], [60, "60"], ["display", "Display"]]
            current: Wallpaper.shaderRate
            onPicked: value => Wallpaper.setShaderRate(value)
        }
    }

    SwitchRow {
        id: behind

        glyph: Theme.glyph.windowMaximize
        title: "Pause behind windows"
        sub: "Windows filling the monitor, maximized or fullscreen"
        checked: IslaState.saved.wallpaperPauseBehindWindows
        focused: group.focusIndex === 2
        onToggled: value => Wallpaper.setPauseBehindWindows(value)
    }
}
