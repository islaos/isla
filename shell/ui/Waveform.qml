pragma ComponentBehavior: Bound

// Now-playing equalizer bars that bob while playing and flatten when paused.
import QtQuick
import qs.services.state
import qs.ui.wave

// The now-playing equalizer: a few rounded bars that bob out of phase while
// `playing`, and sink to a flat row of dots when paused. Under reduced
// motion they hold still at uneven heights while playing.
//
// A bar's level is 0.3 + 0.35 * (1 + sin(a t + b)) * (0.55 + 0.45 *
// sin(c t + d)): a raised sine deepened (0.9) by a second one, which an
// Oscillator (Isla.Wave) writes straight into the bar's height, so no
// script runs per frame. Its clock runs only while playing, shown and not
// under reduced motion, and keeps its place in between. Without Isla.Wave
// the bars hold still at their first heights while playing.
Item {
    id: wave

    property bool playing: false
    property color color: Theme.accent
    property int bars: 4
    property real barWidth: 3
    property real gap: 2

    implicitWidth: bars * barWidth + (bars - 1) * gap
    implicitHeight: 14

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: wave.gap

        Repeater {
            model: wave.bars

            delegate: Rectangle {
                id: bar

                required property int index
                property QtObject level: null

                // The bar's height at clock time `t`: two sines per bar with
                // unrelated periods read as music rather than a spinner. The
                // level never leaves 0.3..1, so the height stays above the
                // bar's width and under the waveform's height.
                function heightAt(t) {
                    const i = index;
                    return wave.implicitHeight * (0.3 + 0.35 * (1 + Math.sin(t * (5.1 + i * 1.3) + i * 1.7)) * (0.55 + 0.45 * Math.sin(t * (2.3 + i * 0.7) + i)));
                }

                // Playing: the wave writes the height (or, without it, the
                // first height holds); paused: the bar sinks to a dot.
                function sync() {
                    if (wave.playing) {
                        sink.stop();
                        if (level)
                            level.enabled = true;
                        else
                            height = heightAt(0);
                    } else {
                        if (level)
                            level.enabled = false;
                        sink.restart();
                    }
                }

                anchors.verticalCenter: parent.verticalCenter
                width: wave.barWidth
                height: wave.barWidth
                radius: wave.barWidth / 2
                color: wave.color

                Component.onCompleted: {
                    level = Waves.create(bar, {
                        target: bar,
                        property: "height",
                        from: Qt.binding(() => 0.3 * wave.implicitHeight),
                        to: Qt.binding(() => wave.implicitHeight),
                        speed: 5.1 + index * 1.3,
                        phase: index * 1.7,
                        depth: 0.9,
                        modSpeed: 2.3 + index * 0.7,
                        modPhase: index,
                        enabled: wave.playing,
                        window: Qt.binding(() => wave.Window.window),
                        running: Qt.binding(() => wave.playing && wave.visible && !Theme.reducedMotion)
                    });
                    if (wave.playing && !level)
                        height = heightAt(0);
                }

                Connections {
                    target: wave

                    function onPlayingChanged() {
                        bar.sync();
                    }
                }

                NumberAnimation {
                    id: sink

                    target: bar
                    property: "height"
                    to: wave.barWidth
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
