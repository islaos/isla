// Dev IPC fakes for the static glances (timer, calendar, media, weather), for the sandbox and its scene scripts.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify
import qs.services.calendar
import qs.services.island
import qs.services.system
import "../apps/spotify/dev/mock/catalog.js" as Catalog
import "../apps/spotify/dev/mock/lyrics.js" as MockLyrics
import "../apps/spotify/dev/ipc/dev-control.js" as Control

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
Scope {
    id: dev

    // Minutes from now (the mock's 13:42), or [days ahead, "hh:mm"].
    function at(when) {
        if (typeof when === "number")
            return new Date(Date.now() + when * 60000);
        const d = new Date();
        d.setDate(d.getDate() + when[0]);
        d.setHours(parseInt(when[1].slice(0, 2)), parseInt(when[1].slice(3)), 0, 0);
        return d;
    }

    function event(id, start, end, title, where, color, meet) {
        return {
            id: id, title: title, start: dev.at(start), end: dev.at(end), allDay: false, calendar: "Trabalho", color: color,
            location: meet ? "" : where, meetUrl: meet ? "https://meet.google.com/xkp-qwrt-tyu" : "", meetCode: meet ? "xkp-qwrt-tyu" : "",
            account: "Trabalho", organizer: { name: "Carla", avatar: "" }, attendees: [], response: "accepted"
        };
    }

    readonly property var lyricLines: ["A mar\u00e9 subiu sem avisar", "levou a areia do lugar", "e eu fiquei pra ver o c\u00e9u mudar de cor", "no vento sul que vem depois", "cabe o que sobrou de n\u00f3s dois", "a mar\u00e9 alta vai passar", "mas deixa o mar no meu olhar"]

    // The mock's lines over the whole track, one every 4 s, as LRC.
    function lrc(seconds) {
        const out = [];
        for (let s = 0, i = 0; s < seconds; s += 4, i++)
            out.push("[" + String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") + ".00] " + dev.lyricLines[i % dev.lyricLines.length]);
        return out.join("\n");
    }

    // Calendar actions in the sandbox: they only log.
    QtObject {
        id: fakeBackend

        function join(id) {
            console.info("isladevcal: join " + id);
        }
        function snooze(id, minutes) {
            console.info("isladevcal: snooze " + id + " " + minutes);
        }
        function decline(id) {
            console.info("isladevcal: decline " + id);
        }
        function dismiss(id) {
            console.info("isladevcal: dismiss " + id);
        }
        function choose(id) {
            console.info("isladevcal: choose " + id);
        }
        function openApp() {
            console.info("isladevcal: openApp");
        }
        function openEvent(id) {
            console.info("isladevcal: openEvent " + id);
        }
    }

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
            return JSON.stringify({ state: t.state, mode: t.mode, label: t.label, remaining: Math.round(t.remaining), duration: t.duration });
        }
    }

    IpcHandler {
        target: "isladevcal"

        function fill(): string {
            Calendar.backend = fakeBackend;
            Calendar.today = [
                dev.event("rev", -252, -222, "Revis\u00e3o de design", "Sala 2", "#c08ef0", false),
                dev.event("daily", 18, 33, "Daily do squad", "", "#5fb4f0", true),
                dev.event("ana", 168, 198, "1:1 com Ana", "Sala 4", "#5fb4f0", false),
                dev.event("pilates", 258, 303, "Pilates", "Est\u00fadio Leve", "#5ccf8f", false)
            ];
            Calendar.tomorrow = [
                dev.event("ciclo", [1, "10:00"], [1, "11:00"], "Planejamento do ciclo", "", "#5fb4f0", true),
                dev.event("jantar", [1, "19:30"], [1, "21:00"], "Jantar com a Elisa", "Centro", "#f6a04d", false)
            ];
            Calendar.ready = true;
            return "ok";
        }
        function clear(): string {
            Calendar.ready = false;
            Calendar.today = [];
            Calendar.tomorrow = [];
            Calendar.meeting = null;
            return "ok";
        }
    }

    IpcHandler {
        id: media

        target: "isladevmedia"

        function play(title: string, artist: string): string {
            if (!Spotify.mock)
                Spotify.mock = true;
            const album = Catalog.albumDefs[0];
            album.tracks[0] = [title, 3, 34];
            album.tracks[1][0] = "Vento Sul";
            Catalog.artists[album.artist].name = artist;
            const text = dev.lrc(214);
            MockLyrics.RECORDS.push(MockLyrics.record(90001 + MockLyrics.RECORDS.length, title, artist, album.name, 214, { syncedLyrics: text, plainLyrics: MockLyrics.stripStamps(text) }));
            Spotify.hold(media);
            Control.apply(Spotify, { track: album.id + "-1", progressMs: 75000, isPlaying: true, liked: false, queue: { fromYou: [album.id + "-2"] } });
            return "ok";
        }
        function pause(): string {
            Control.apply(Spotify, { isPlaying: false });
            return "ok";
        }
        function stop(): string {
            Control.apply(Spotify, { track: null, isPlaying: false });
            Spotify.release(media);
            return "ok";
        }
    }

    IpcHandler {
        target: "isladevweather"

        function fake(): string {
            const w = Weather;
            w.fake = true;
            w.place = "Lisbon";
            w.temperature = 20;
            w.code = 3;
            w.day = true;
            w.hours = [[14, 3, 20], [15, 3, 21], [16, 2, 21], [17, 61, 18], [18, 65, 17], [19, 61, 16]].map(h => ({ hour: h[0], code: h[1], day: true, temp: h[2], chance: h[0] >= 17 ? 80 : 20 }));
            w.rainHour = 17;
            w.rainChance = 80;
            w.min = 14;
            w.max = 22;
            w.updatedAt = Date.now() - 12 * 60000;
            w.ready = true;
            return "ok";
        }
        // Night light's place: "lat lon name", or "" for none (not
        // known yet). Sets the coordinates only; the forecast is untouched.
        function place(spec: string): string {
            const p = spec.trim().split(/\s+/);
            Weather.latitude = p.length >= 2 ? Number(p[0]) : NaN;
            Weather.longitude = p.length >= 2 ? Number(p[1]) : NaN;
            Weather.place = p.slice(2).join(" ");
            return "ok";
        }
        function clear(): string {
            Weather.ready = false;
            Weather.fake = false;
            Weather.hours = [];
            Weather.rainHour = -1;
            return "ok";
        }
    }
}
