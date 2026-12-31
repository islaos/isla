// One app on the Sound page: its icon and name, its own volume slider and value, and the chip that moves it to another output.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.ui

// The concept's Sound page app: the icon and name with the routing chip on
// the right (6 above, 28 tall), then the volume slider row (the `volumeMedium`
// glyph, the slider, the value). Where the app plays is the output its link
// group leads to (Audio.targetOf; PwNodeLinkTracker only follows links into a
// playback stream); before it links, the default output. Keyboard stops: the
// slider (`focusIndex` 0), the chip (1).
Item {
    id: app

    required property var stream
    property int focusIndex: -1

    readonly property var target: Audio.targetOf(stream) ?? Audio.output
    readonly property real level: stream.audio ? Math.min(1, stream.audio.volume) : 0

    function step(dir) {
        slider.step(dir);
    }

    function cycle() {
        Audio.route(stream, Audio.nextOutput(target));
    }

    width: parent ? parent.width : 0
    implicitHeight: 34 + slider.implicitHeight

    Artwork {
        x: 12
        y: 8
        size: 24
        icon: true
        source: Audio.appIcon(app.stream)
    }

    Text {
        x: 48
        y: 6
        width: chip.x - x - 8
        height: 28
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: Audio.appName(app.stream)
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    RouteChip {
        id: chip

        x: app.width - width - 12
        y: 6
        device: Audio.name(app.target)
        moved: app.target !== null && app.target !== Audio.output
        focused: app.focusIndex === 1
        onClicked: app.cycle()
    }

    SliderRow {
        id: slider

        y: 34
        pressable: false
        glyph: Theme.glyph.volumeMedium
        buttonLabel: qsTrId("control.appStream.volume")
        sliderLabel: qsTrId("control.appStream.volume2").arg(Audio.appName(app.stream))
        value: app.level
        valueText: Math.round(app.level * 100) + "%"
        focusedPart: app.focusIndex === 0 ? "slider" : ""
        onMoved: v => {
            if (app.stream.audio)
                app.stream.audio.volume = v;
        }
    }
}
