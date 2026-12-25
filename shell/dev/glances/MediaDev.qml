// Dev IPC for the media glance: a fake now playing (isladevmedia play, pause, stop).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify
import "../../apps/spotify/dev/mock/catalog.js" as Catalog
import "../../apps/spotify/dev/mock/lyrics.js" as MockLyrics
import "../../apps/spotify/dev/ipc/dev-control.js" as Control

Scope {
    id: dev

    readonly property var lyricLines: ["A mar\u00e9 subiu sem avisar", "levou a areia do lugar", "e eu fiquei pra ver o c\u00e9u mudar de cor", "no vento sul que vem depois", "cabe o que sobrou de n\u00f3s dois", "a mar\u00e9 alta vai passar", "mas deixa o mar no meu olhar"]

    // The mock's lines over the whole track, one every 4 s, as LRC.
    function lrc(seconds) {
        const out = [];
        for (let s = 0, i = 0; s < seconds; s += 4, i++)
            out.push("[" + String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0") + ".00] " + dev.lyricLines[i % dev.lyricLines.length]);
        return out.join("\n");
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
            MockLyrics.RECORDS.push(MockLyrics.record(90001 + MockLyrics.RECORDS.length, title, artist, album.name, 214, {
                syncedLyrics: text,
                plainLyrics: MockLyrics.stripStamps(text)
            }));
            Spotify.hold(media);
            Control.apply(Spotify, {
                track: album.id + "-1",
                progressMs: 75000,
                isPlaying: true,
                liked: false,
                queue: {
                    fromYou: [album.id + "-2"]
                }
            });
            return "ok";
        }
        function pause(): string {
            Control.apply(Spotify, {
                isPlaying: false
            });
            return "ok";
        }
        function stop(): string {
            Control.apply(Spotify, {
                track: null,
                isPlaying: false
            });
            Spotify.release(media);
            return "ok";
        }
    }
}
