// One app on the Sound page: its icon and name, its own volume slider and value, and the chip that moves it to another output.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.ui

// HANDOFF "App volumes": the app icon 24 (Isla icon theme, tile style),
// the name 64 wide 13, the slider, the value; under it, from x 48, the
// routing chip, 4 above the next app. Where the app plays is the output
// its link group leads to (Audio.targetOf; PwNodeLinkTracker only follows
// links into a playback stream); before it links, the default output.
// Keyboard stops: the slider (`focusIndex` 0), the chip (1).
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
    implicitHeight: 48 + 28 + 4

    Artwork {
        x: 12
        y: 12
        size: 24
        icon: true
        source: Audio.appIcon(app.stream)
    }

    Text {
        x: 48
        y: 0
        width: 64
        height: 48
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: Audio.appName(app.stream)
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Slider {
        id: slider

        x: 48 + 64 + 12 - 8
        y: 12
        width: percent.x - 12 + 8 - x
        value: app.level
        label: Audio.appName(app.stream) + " volume"
        focused: app.focusIndex === 0
        onMoved: v => {
            if (app.stream.audio)
                app.stream.audio.volume = v;
        }
    }

    Text {
        id: percent

        anchors.right: parent.right
        anchors.rightMargin: 12
        width: 48
        height: 48
        horizontalAlignment: Text.AlignRight
        verticalAlignment: Text.AlignVCenter
        text: Math.round(app.level * 100) + "%"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: { "tnum": 1 }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    RouteChip {
        x: 48
        y: 48
        device: Audio.name(app.target)
        moved: app.target !== null && app.target !== Audio.output
        focused: app.focusIndex === 1
        onClicked: app.cycle()
    }
}
