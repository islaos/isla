// Dev IPC fakes for the static glances (timer, calendar, media, weather, system), for the sandbox and its scene scripts.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.dev.glances
import qs.services.island

// `isla-sandbox qs ipc call <target> <fn> <args>`; each returns "ok" or a
// short state string.
//
//   isladevtimer   start <seconds> <label>   counts down (the shared TimerService)
//                  pause                     pauses (resume with start again or the card)
//                  finish                    jumps to zero and rings (finished() fires)
//                  idle                      back to idle (Zerar)
//                  state                     { state, mode, label, remaining, duration } as JSON
//   isladevcal     fill                      the mock agenda (data.js): today and tomorrow,
//                                            relative to now so "Daily do squad" starts in 18 min
//                  clear                     empties the provider (glances hidden)
//   isladevmedia   play <title> <artist>     a fake now playing: switches Spotify to its mock
//                                            backend (as ISLA_SPOTIFY_MOCK=1 does), renames the
//                                            mock's first track and artist, gives it synced
//                                            lyrics (the gestures mock's lines, 4 s each) and
//                                            plays it at 1:15 of 3:34 with "Vento Sul" queued
//                  pause, stop               pauses; stops (no track: Mídia and Letra hide)
//   isladevweather fake                      20° Nublado in Lisbon, six hours, rain at 17h (80%)
//                  place "<lat> <lon> <name>"  night light's place ("" for none: not known yet)
//                  clear                     no weather (Clima hidden) until the next real answer
//   isladevrecorder record <monitor>, saved, failed   fake recorder glances
//   isladevbattery set <kind> <percent> <charging>, sleep <kind> <asleep>, remove <kind>,
//                  game <running>, state   the fake devices' battery, and a fake running game
//   isladevsystem  fake                      invented load, disks and processes in place of this
//                                            machine's; `clear` lets the helper's samples back
Scope {
    id: dev

    BatteryDev {}
    CalDev {}
    SystemDev {}
    MediaDev {}
    WeatherDev {}
    RecorderDev {}

    IpcHandler {
        target: "isladevtimer"

        function start(seconds: int, label: string): string {
            TimerService.start(seconds * 1000, label);
            return "ok";
        }
        function pause(): string {
            TimerService.pause();
            return "ok";
        }
        function finish(): string {
            TimerService.finish();
            return "ok";
        }
        function idle(): string {
            TimerService.reset();
            return "ok";
        }
        function state(): string {
            const t = TimerService;
            return JSON.stringify({
                state: t.state,
                mode: t.mode,
                label: t.label,
                remaining: Math.round(t.remaining),
                duration: t.duration
            });
        }
    }
}
