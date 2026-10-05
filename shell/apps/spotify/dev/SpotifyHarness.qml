// Dev harness: SpotifyView in a floating window, driven over IPC, with mock or live data.
//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify
import qs.services.state
import qs.ui

// Dev harness: SpotifyView in a plain floating window, hung from a black
// island shape that springs to the view's preferred size like the real
// island does. The symlinks next to this file make `qs.*` resolve from here.
//
//   ISLA_SPOTIFY_MOCK=1 qs -p apps/spotify/dev/SpotifyHarness.qml   mocked data
//   qs -p apps/spotify/dev/SpotifyHarness.qml                         live (real config and token)
//
// Drive it over IPC (`qs -p apps/spotify/dev/SpotifyHarness.qml ipc call spotifydev <fn> <arg>`):
//   scenario playing|paused|idle|noDevice|premium   auth unconfigured|signedOut|authorizing|ready
//   open, hide, player, browse <section>, search <text>, key <Down|Return|Escape|a|...>
//   notice <text>, shot <name> (writes /tmp/island-dev/spotify-<name>.png), state
ShellRoot {
    id: harness

    property bool open: true

    FloatingWindow {
        id: win

        title: "Spotify Isla harness"
        implicitWidth: 780
        implicitHeight: 540
        color: "#3a3d44"

        Item {
            id: stage

            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#4a5160"
                    }
                    GradientStop {
                        position: 1
                        color: "#23262d"
                    }
                }
            }

            Spring {
                id: widthSpring

                target: harness.open ? view.preferredWidth : 190
                response: 0.44
                dampingFraction: 0.78
            }
            Spring {
                id: heightSpring

                target: harness.open ? view.preferredHeight : 32
                response: 0.5
                dampingFraction: 0.78
            }
            Spring {
                id: radiusSpring

                target: harness.open ? view.outerRadius : 16
                response: 0.42
                dampingFraction: 0.9
            }

            IslaShape {
                id: shape

                x: Math.round((stage.width - width) / 2)
                bodyWidth: widthSpring.value
                bodyHeight: heightSpring.value
                radius: radiusSpring.value

                MouseArea {
                    anchors.fill: parent
                    enabled: !harness.open
                    onClicked: harness.open = true
                }

                Item {
                    x: shape.shoulder
                    width: shape.bodyWidth
                    height: shape.bodyHeight
                    clip: true

                    SpotifyView {
                        id: view

                        x: Math.round((parent.width - width) / 2)
                        width: preferredWidth
                        height: preferredHeight
                        shown: harness.open
                        onClose: harness.open = false
                    }
                }
            }

            Text {
                x: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                text: (Spotify.mock ? "mock " : "live ") + Spotify.authState + "  " + view.mode + "  " + Math.round(view.preferredWidth) + "x" + Math.round(view.preferredHeight)
                font.family: Theme.font
                font.pixelSize: 11
                color: "#9aa0aa"
                visible: harness.showStatus
            }
        }
    }

    property bool showStatus: true

    IpcHandler {
        target: "spotifydev"

        function scenario(name: string): void {
            Spotify.setMockScenario(name);
        }

        function auth(name: string): void {
            Spotify.mockAuth = name;
        }

        function open(): void {
            harness.open = true;
        }

        function hide(): void {
            harness.open = false;
        }

        function player(): void {
            view.collapse();
        }

        function browse(section: string): void {
            view.showSection(section);
        }

        function search(text: string): void {
            view.openSearch(text);
        }

        function notice(text: string): void {
            Spotify.say(text, true);
        }

        function latency(ms: int): void {
            Spotify.mockLatency = ms;
        }

        function status(visible: bool): void {
            harness.showStatus = visible;
        }

        // Feeds the view's key handler a synthetic key, as if typed.
        // Prefix with "shift+" or "ctrl+"; a single character types it.
        function key(name: string): string {
            let mods = 0;
            let rest = name;
            while (rest.indexOf("+") > 0) {
                const m = rest.substring(0, rest.indexOf("+"));
                rest = rest.substring(rest.indexOf("+") + 1);
                if (m === "shift")
                    mods |= Qt.ShiftModifier;
                if (m === "ctrl")
                    mods |= Qt.ControlModifier;
            }
            const single = rest.length === 1;
            const code = single ? rest.toUpperCase().charCodeAt(0) : Qt["Key_" + rest];
            const event = { key: code, modifiers: mods, text: single ? rest : (rest === "Space" ? " " : ""), accepted: false };
            const inField = view.browserView.inField;
            const handled = view.handleKey(event, inField);
            // What a focused TextInput would do with keys the view passes on.
            if (!handled && inField && single)
                view.browserView.focusField(view.browserView.query + rest);
            return handled ? "handled" : "passed";
        }

        function shot(name: string): void {
            stage.grabToImage(result => {
                result.saveToFile("/tmp/island-dev/spotify-" + name + ".png");
                console.log("saved", name);
            });
        }

        function state(): string {
            const b = view.browserView;
            return JSON.stringify({
                mode: view.mode,
                auth: Spotify.authState,
                size: [view.preferredWidth, view.preferredHeight],
                section: b.section,
                depth: b.depth,
                page: b.page ? { kind: b.page.kind, title: b.page.title, loading: b.page.loading, error: b.page.error, rows: b.rows.length, next: b.page.next !== "" } : null,
                selected: b.selected,
                selectedTitle: b.selectedRow ? b.selectedRow.title : "",
                inField: b.inField,
                query: b.query,
                track: Spotify.track ? Spotify.track.title + " / " + Spotify.track.artists : null,
                playing: Spotify.isPlaying,
                progress: Math.round(Spotify.progressMs),
                shuffle: Spotify.shuffle,
                repeat: Spotify.repeat,
                volume: Spotify.volume,
                liked: Spotify.liked,
                device: Spotify.device ? Spotify.device.name : null,
                context: Spotify.contextUri,
                notice: Spotify.notice,
                authError: Spotify.authError
            });
        }
    }
}
