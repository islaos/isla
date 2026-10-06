// The Timer glance's quick actions and menu head per timer state (gestures SPEC 4.4, mock actions.js).
.pragma library
.import "../parts/format.js" as Fmt

const G = {
    timer: String.fromCodePoint(0xF13AB),
    idle: String.fromCodePoint(0xF051B),
    bell: String.fromCodePoint(0xF009E),
    play: String.fromCodePoint(0xF040A),
    pause: String.fromCodePoint(0xF03E4),
    plus: String.fromCodePoint(0xF0415),
    restart: String.fromCodePoint(0xF0709),
    stop: String.fromCodePoint(0xF04DB)
};

// `t` is the TimerService singleton.
function head(t) {
    if (t.state === "done")
        return { glyph: G.bell, text: t.label + " ", bold: "done" };
    if (t.state === "idle")
        return { glyph: G.idle, text: "Timer ", bold: "stopped" };
    const running = t.state === "running";
    return { glyph: G.timer, text: t.label + ", ", bold: Fmt.face(t.remaining), tail: running ? " left" : " (paused)" };
}

function idleRows(t) {
    const start = min => () => t.start(min * 60000);
    return [
        { label: "Start 5 min", glyph: G.play, run: start(5) },
        { label: "10 min", glyph: G.play, run: start(10) },
        { label: "25 min", glyph: G.play, hint: "Pomodoro", run: start(25) }
    ];
}

function doneRows(t) {
    return [
        { label: "Stop the alarm", glyph: G.stop, run: () => t.stopAlarm() },
        { label: "+1 min", glyph: G.plus, run: () => t.addMinute() },
        { label: "Repeat 5 min", glyph: G.restart, run: () => t.start(5 * 60000) }
    ];
}

function runningRows(t) {
    const running = t.state === "running";
    return [
        { label: running ? "Pause" : "Resume", glyph: running ? G.pause : G.play, keep: true, run: () => t.togglePause() },
        { label: "+1 min", glyph: G.plus, keep: true, run: () => t.addMinute() },
        { label: "Reset", glyph: G.restart, hint: Fmt.face(t.duration), run: () => t.reset() }
    ];
}

function rows(t) {
    if (t.state === "idle")
        return idleRows(t);
    if (t.state === "done")
        return doneRows(t);
    return runningRows(t);
}
