pragma ComponentBehavior: Bound

// The Control center's front: the head with the layout chip, the apps using the microphone, a camera or the screen, the quick toggle tiles, and the quick volume slider into the Sound page.
import QtQuick
import qs.control.inuse
import qs.control.parts
import qs.services.audio
import qs.services.display
import qs.services.privacy
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "Control center screen". Opened by Super+C the head shows the
// `tune` icon, "Control center" and the key; opened from the panel, a
// back button to it. The quick sliders group holds the volume row (its
// glyph mutes, its link opens Sound) and, where a monitor answers DDC/CI,
// the brightness row: one slider for every such monitor (the first one's
// level), its glyph and link opening the Display page.
ControlPage {
    id: page

    // Something uses the microphone, a camera or the screen: the "In use"
    // group leads. Only its microphone rows (Mute) take a key stop.
    readonly property bool inUse: InUse.any
    readonly property bool brightness: Ddc.usable.length > 0

    title: qsTrId("control.frontPage.controlCenter")
    sub: IslaState.keyText("control") // i18n: not text
    glyph: Theme.glyph.tune
    trailing: Component {
        LayoutChip {}
    }
    sections: [view.keys.group("inuse", inUse ? Captures.streams.length : 0, 1, () => inUseGroup.toggleMic()), view.keys.group("tiles", grid.stops, grid.cols * 2, i => grid.activate(i)),
        // One per row for the arrows: Up and Down walk mute, slider and
        // link; Left and Right move the slider.
        view.keys.group("sliders", brightness ? 6 : 3, 1, i => page.pressSlider(i), (i, dir) => page.adjustSlider(i, dir))]

    function pressSlider(i) {
        if (i === 0)
            SystemStatus.toggleMute();
        else if (i === 2)
            view.go("sound");
        else if (i === 3 || i === 5)
            view.go("display");
    }

    function adjustSlider(i, dir) {
        if (i === 1)
            volume.step(dir);
        else if (i === 4)
            Ddc.stepAll(dir);
        else
            return false;
        return true;
    }

    // The bus map loads at once (the brightness row needs it); the levels
    // are read once the card has opened, so ddcutil starting never
    // competes with its motion.
    Component.onCompleted: Ddc.ensure()

    Timer {
        running: page.shown
        interval: 500
        onTriggered: Ddc.refresh()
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
            buttonLabel: SystemStatus.muted ? qsTrId("control.frontPage.unmute") : qsTrId("control.frontPage.mute")
            sliderLabel: qsTrId("control.frontPage.volume")
            value: SystemStatus.muted ? 0 : SystemStatus.volume
            link: SystemStatus.audioReady ? Audio.name(SystemStatus.sink) : qsTrId("control.frontPage.sound")
            focusedPart: ["button", "slider", "link"][stop] ?? ""
            onButtonClicked: SystemStatus.toggleMute()
            onMoved: v => SystemStatus.setVolume(v)
            onLinkClicked: page.view.go("sound")
        }

        SliderRow {
            id: brightRow

            readonly property int stop: page.view.keys.indexIn("sliders") - 3

            visible: page.brightness
            glyph: Theme.glyph.brightness
            buttonLabel: qsTrId("control.frontPage.display")
            sliderLabel: qsTrId("control.frontPage.brightnessEveryMonitor")
            value: Ddc.level() / 100
            sliderEnabled: Ddc.known
            link: Ddc.usable.length === 2 ? qsTrId("control.frontPage.bothMonitors") : Ddc.usable.length > 2 ? qsTrId("control.frontPage.allMonitors") : qsTrId("control.frontPage.display")
            focusedPart: ["button", "slider", "link"][stop] ?? ""
            onButtonClicked: page.view.go("display")
            onMoved: v => Ddc.setAll(v * 100)
            onLinkClicked: page.view.go("display")
        }
    }
}
