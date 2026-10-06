pragma ComponentBehavior: Bound

// Now-playing equalizer bars that bob while playing and flatten when paused.
import QtQuick
import qs.services.state

// The now-playing equalizer: a few rounded bars that bob out of phase while
// `playing`, and sink to a flat row of dots when paused. Under reduced
// motion they hold still at uneven heights while playing.
Item {
    id: wave

    property bool playing: false
    property color color: Theme.accent
    property int bars: 4
    property real barWidth: 3
    property real gap: 2

    implicitWidth: bars * barWidth + (bars - 1) * gap
    implicitHeight: 14

    // Seconds since start, advanced only while playing.
    property real t: 0

    FrameAnimation {
        running: wave.playing && wave.visible && !Theme.reducedMotion
        onTriggered: wave.t += frameTime
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: wave.gap

        Repeater {
            model: wave.bars

            delegate: Rectangle {
                required property int index

                // Two sines per bar with unrelated periods read as music
                // rather than a loading spinner.
                readonly property real level: wave.playing
                    ? 0.3 + 0.35 * (1 + Math.sin(wave.t * (5.1 + index * 1.3) + index * 1.7)) * (0.55 + 0.45 * Math.sin(wave.t * (2.3 + index * 0.7) + index))
                    : 0

                anchors.verticalCenter: parent.verticalCenter
                width: wave.barWidth
                height: Math.max(wave.barWidth, wave.implicitHeight * Math.min(1, level))
                radius: wave.barWidth / 2
                color: wave.color

                Behavior on height {
                    enabled: !wave.playing
                    NumberAnimation {
                        duration: 220
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
