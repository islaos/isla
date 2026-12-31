// The Timer glance's quick actions and menu head per timer state (gestures SPEC 4.4, mock actions.js).
.pragma library
.import "../parts/format.js" as Fmt
.import "../../services/i18n/emphasis.js" as Emphasis

const G = {
    timer: String.fromCodePoint(0xf13ab),
    idle: String.fromCodePoint(0xf051b),
    bell: String.fromCodePoint(0xf009e),
    play: String.fromCodePoint(0xf040a),
    pause: String.fromCodePoint(0xf03e4),
    plus: String.fromCodePoint(0xf0415),
    restart: String.fromCodePoint(0xf0709),
    stop: String.fromCodePoint(0xf04db),
};

// `t` is the TimerService singleton.
function head(t) {
    if (t.state === "done")
        return Object.assign({ glyph: G.bell }, Emphasis.split(qsTrId("glances.actions.done"), [t.label]));
    if (t.state === "idle")
        return Object.assign({ glyph: G.idle }, Emphasis.split(qsTrId("glances.actions.timerStopped")));
    const sentence = t.state === "running" ? qsTrId("glances.actions.left") : qsTrId("glances.actions.paused");
    return Object.assign({ glyph: G.timer }, Emphasis.split(sentence, [t.label, Fmt.face(t.remaining)]));
}

function idleRows(t) {
    const start = (min) => () => t.start(min * 60000);
    return [
        { label: qsTrId("glances.actions.start5Min"), glyph: G.play, run: start(5) },
        { label: qsTrId("glances.actions.10Min"), glyph: G.play, run: start(10) },
        {
            label: qsTrId("glances.actions.25Min"),
            glyph: G.play,
            hint: qsTrId("glances.actions.pomodoro"),
            run: start(25),
        },
    ];
}

function doneRows(t) {
    return [
        { label: qsTrId("glances.actions.stopTheAlarm"), glyph: G.stop, run: () => t.stopAlarm() },
        { label: qsTrId("glances.actions.1Min"), glyph: G.plus, run: () => t.addMinute() },
        { label: qsTrId("glances.actions.repeat5Min"), glyph: G.restart, run: () => t.start(5 * 60000) },
    ];
}

function runningRows(t) {
    const running = t.state === "running";
    return [
        {
            label: running ? qsTrId("glances.actions.pause") : qsTrId("glances.actions.resume"),
            glyph: running ? G.pause : G.play,
            keep: true,
            run: () => t.togglePause(),
        },
        { label: qsTrId("glances.actions.1Min"), glyph: G.plus, keep: true, run: () => t.addMinute() },
        { label: qsTrId("glances.actions.reset"), glyph: G.restart, hint: Fmt.face(t.duration), run: () => t.reset() },
    ];
}

function rows(t) {
    if (t.state === "idle") return idleRows(t);
    if (t.state === "done") return doneRows(t);
    return runningRows(t);
}
