// One equalizer band: its value in dB over a vertical slider over its frequency. The thumb travels unless the user is moving it.
import QtQuick
import qs.services.state
import qs.ui.motion

// `label` is the helper's ("10000 Hz"). `shown` is the sprung level, which
// the curve follows.
Item {
    id: band

    property string label
    property real value: 0
    property real from: -6
    property real to: 6
    property bool focused: false
    readonly property real hertz: parseFloat(label)
    readonly property real shown: travel.value

    signal picked(int value)

    function ask(next) {
        picked(Math.round(Math.max(from, Math.min(to, next))));
    }

    function nudge(dir) {
        own.restart();
        ask(value + dir);
    }

    implicitHeight: 188

    Accessible.role: Accessible.Slider
    Accessible.name: qsTrId("settings.headsetPage.nHertz").arg(band.hertz)
    Accessible.onIncreaseAction: nudge(1)
    Accessible.onDecreaseAction: nudge(-1)

    Timer {
        id: own

        interval: 600
    }

    ValueSpring {
        id: travel

        target: band.value
        follow: track.pressed || own.running
        window: band.Window.window
    }

    Text {
        readonly property int level: Math.round(travel.value)

        anchors.horizontalCenter: parent.horizontalCenter
        height: 14
        verticalAlignment: Text.AlignVCenter
        text: level > 0 ? "+" + level : level
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }

    BandTrack {
        id: track

        anchors.horizontalCenter: parent.horizontalCenter
        y: 18
        level: travel.value
        from: band.from
        to: band.to
        focused: band.focused
        onPicked: next => band.ask(next)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 166
        text: band.hertz >= 1000 ? band.hertz / 1000 + "k" : band.hertz
        font.family: Theme.font
        font.pixelSize: Theme.fs(10)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
