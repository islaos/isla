pragma ComponentBehavior: Bound

// The Control center's front: the head with the layout chip, the apps using the microphone, the quick toggle tiles, and the quick volume slider into the Sound page.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "Control center screen". Opened by Super+C the head shows the
// `tune` icon, "Control center" and the key; opened from the panel, a
// back button to it. The quick sliders group holds the volume row (its
// glyph mutes, its link opens Sound); the brightness row joins it with
// DDC/CI (slice 7).
ControlPage {
    id: page

    // Something records a microphone: the "In use" group leads.
    readonly property bool inUse: Captures.streams.length > 0

    title: "Control center"
    sub: "Super+C"
    glyph: Theme.glyph.tune
    trailing: Component {
        LayoutChip {}
    }
    sections: [
        view.keys.group("inuse", inUse ? Captures.streams.length : 0, 1, () => inUseGroup.toggleMic()),
        view.keys.group("tiles", grid.stops, grid.cols * 2, i => grid.activate(i)),
        // One per row for the arrows: Up and Down walk mute, slider and
        // link; Left and Right move the slider.
        view.keys.group("sliders", 3, 1, i => page.pressSlider(i), (i, dir) => page.adjustSlider(i, dir))
    ]

    function pressSlider(i) {
        if (i === 0)
            SystemStatus.toggleMute();
        else if (i === 2)
            view.go("sound");
    }

    function adjustSlider(i, dir) {
        if (i !== 1)
            return false;
        volume.step(dir);
        return true;
    }

    InUseGroup {
        id: inUseGroup

        view: page.view
        shown: page.shown && page.inUse
        delay: 80
        focusIndex: page.view.keys.indexIn("inuse")
    }

    // Sections 40 ms apart from 80 (HANDOFF "Motion").
    Reveal {
        width: parent.width
        height: grid.implicitHeight
        shown: page.shown
        delay: page.inUse ? 120 : 80
        fromScale: 0.96

        TileGrid {
            id: grid

            width: parent.width
            view: page.view
            focusIndex: page.view.keys.indexIn("tiles")
        }
    }

    Group {
        shown: page.shown
        delay: page.inUse ? 160 : 120

        SliderRow {
            id: volume

            readonly property int stop: page.view.keys.indexIn("sliders")

            glyph: SystemStatus.volumeGlyph
            buttonLabel: SystemStatus.muted ? "Unmute" : "Mute"
            sliderLabel: "Volume"
            value: SystemStatus.muted ? 0 : SystemStatus.volume
            link: SystemStatus.audioReady ? Audio.name(SystemStatus.sink) : "Sound"
            focusedPart: ["button", "slider", "link"][stop] ?? ""
            onButtonClicked: SystemStatus.toggleMute()
            onMoved: v => SystemStatus.setVolume(v)
            onLinkClicked: page.view.go("sound")
        }
    }
}
