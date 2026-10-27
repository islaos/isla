// What the viewer's transport sets on the video: playing, volume, mute, Loop and the speed, kept from one video to the next while the viewer is open.
import QtQml

// `speeds` are the steps [ and ] walk; `step(dir)` moves along them,
// `nudge(delta)` the volume (5% a press) in 0..1.
QtObject {
    readonly property var speeds: [0.5, 1, 1.5, 2]

    property bool playing: true
    property real volume: 1
    property bool muted: false
    property bool loop: false
    property real speed: 1

    function step(dir) {
        const i = speeds.indexOf(speed);
        speed = speeds[Math.max(0, Math.min(speeds.length - 1, (i < 0 ? 1 : i) + dir))];
    }

    function nudge(delta) {
        volume = Math.max(0, Math.min(1, Math.round((volume + delta) * 100) / 100));
        if (delta > 0)
            muted = false;
    }
}
