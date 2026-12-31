// Dev IPC for the lock screen (isladevlock, ISLA_DEV=1 only): its state as JSON, a fake player, the leaving and arriving motions without unlocking, and frame times for tools/lock/lock-perf.sh.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.lock
import qs.services.system

// Never loaded by the installed isla-lock (its wrapper sets ISLA_DEV=0).
//   state()           {secure, leaving, busy, ready, failure, tries, caps,
//                     layout, hidden, weather, media, action, error, hint,
//                     wakes, clock, surfaces}
//   media(t, a, on)   a fake player: title, artist, playing ("" clears)
//   leave() / come()  the card shrinks into the pill / grows back, the lock
//                     held all along (to measure the unlock and the lock-in)
//   framesStart(scr)  records when that screen's surface swaps its frames;
//   framesStop()      answers the gaps between them in ms, space separated
Scope {
    id: dev

    required property var session
    property string recorded: ""
    property var times: []
    readonly property QtObject window: recorded === "" ? null : session.surfaceOn(recorded)?.quickWindow ?? null

    Connections {
        target: dev.window
        enabled: dev.window !== null

        function onFrameSwapped() {
            if (dev.times.length < 14400)
                dev.times.push(Date.now());
        }
    }

    IpcHandler {
        target: "isladevlock"

        function state(): string {
            return JSON.stringify({
                secure: dev.session.secure,
                leaving: dev.session.leaving,
                busy: LockAuth.busy,
                ready: LockAuth.ready,
                failure: LockAuth.failure,
                tries: LockAuth.tries,
                caps: LockKeyboard.capsLock,
                layout: LockKeyboard.layoutCode,
                hidden: LockFacts.hidden,
                weather: LockFacts.weatherText,
                media: LockMedia.present ? LockMedia.title + " / " + LockMedia.artist : "",
                action: LockPower.action,
                error: LockPower.error,
                hint: LockHint.sent ?? null,
                wakes: LockResume.wakes,
                clock: Clock.time,
                surfaces: dev.session.screenNames
            });
        }

        function media(title: string, artist: string, playing: bool): string {
            LockMedia.fake = title === "" ? null : {
                title: title,
                artist: artist,
                playing: playing
            };
            return LockMedia.present ? "ok" : "cleared"; // i18n: not text
        }

        function leave(): string {
            dev.session.leaving = true;
            return "ok"; // i18n: not text
        }

        function come(): string {
            if (!dev.session.unlocking)
                dev.session.leaving = false;
            return "ok"; // i18n: not text
        }

        function framesStart(screen: string): string {
            if (!dev.session.surfaceOn(screen))
                return "no surface"; // i18n: not text
            dev.times = [];
            dev.recorded = screen;
            return "ok"; // i18n: not text
        }

        function framesStop(): string {
            const t = dev.times;
            dev.recorded = "";
            dev.times = [];
            const gaps = [];
            for (let i = 1; i < t.length; i++)
                gaps.push(t[i] - t[i - 1]);
            return gaps.join(" ");
        }
    }
}
