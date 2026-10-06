// Dev harness: SpotifyView in a floating window, driven over IPC, with mock or live data.
//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.spotify
import qs.services.state
import qs.ui

// Dev harness: SpotifyView in a plain floating window, hung from an island
// shape (rest color folded, sheet open) that springs to the view's preferred
// size like the real island does. The window's grey gradient and the status
// line stand in for a wallpaper, so they keep fixed colors in every theme.
// The symlinks next to this file make `qs.*` resolve from here.
//
//   ISLA_SPOTIFY_MOCK=1 qs -p apps/spotify/dev/SpotifyHarness.qml   mocked data
//   qs -p apps/spotify/dev/SpotifyHarness.qml                         live (real config and token)
//
// Drive it over IPC with the same `spotifydev` handler the real shell loads
// in mock mode (ipc/SpotifyDevHook.qml; its header lists the functions):
//   qs -p apps/spotify/dev/SpotifyHarness.qml ipc call spotifydev state
// plus `spotifyharness shot <name>` (writes /tmp/island-dev/spotify-<name>.png)
// and `spotifyharness status <bool>` (the status line).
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

            // IslaWindow's springs: growing overshoots a little, tucking
            // back in is firmer.
            Spring {
                id: widthSpring

                target: harness.open ? view.preferredWidth : 190
                response: harness.open ? 0.44 : 0.38
                dampingFraction: harness.open ? 0.74 : 0.86
            }
            Spring {
                id: heightSpring

                target: harness.open ? view.preferredHeight : 32
                response: harness.open ? 0.5 : 0.4
                dampingFraction: harness.open ? 0.72 : 0.88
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
                openness: harness.open ? 1 : 0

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
                font.pixelSize: Theme.fs(11)
                color: "#9aa0aa"
                visible: harness.showStatus
            }
        }
    }

    property bool showStatus: true

    // The shared dev IPC, by path so it shares the mock backend instance
    // with the service (both resolve under apps/spotify/dev).
    Loader {
        Component.onCompleted: setSource("apps/spotify/dev/ipc/SpotifyDevHook.qml", {
            view: view,
            hostName: "harness",
            controls: {
                open: () => harness.open = true,
                close: () => harness.open = false,
                isOpen: () => harness.open
            }
        })
    }

    IpcHandler {
        target: "spotifyharness"

        function status(visible: bool): void {
            harness.showStatus = visible;
        }

        function shot(name: string): void {
            stage.grabToImage(result => {
                result.saveToFile("/tmp/island-dev/spotify-" + name + ".png");
                console.log("saved", name);
            });
        }
    }
}
