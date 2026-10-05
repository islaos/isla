//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Island shell: a Dynamic Island style pill at the top of every monitor that
// is both the status bar and the app launcher.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: IslaWindow {}
    }

    // `qs -p <dir> ipc call isla toggleLauncher`
    IpcHandler {
        target: "isla"

        function toggleLauncher(): void {
            IslaState.toggleLauncher();
        }

        function openLauncher(): void {
            IslaState.openLauncher();
        }

        function closeLauncher(): void {
            IslaState.closeLauncher();
        }

        // Floating over windows (default) or reserving the pill's strip.
        // Persisted across restarts.
        function toggleReserve(): void {
            IslaState.toggleReserve();
        }

        // Do Not Disturb: notifications go to the history without a banner;
        // critical ones still show. Persisted across restarts.
        function toggleDnd(): void {
            IslaState.toggleDnd();
        }

        // Opens the expanded island on the focused monitor, as a hover
        // would; closes on the next call or when the pointer moves away.
        function togglePeek(): void {
            IslaState.togglePeek();
        }

        // The Spotify app view on the focused monitor.
        function toggleSpotify(): void {
            IslaState.toggleSpotify();
        }

        function openSpotify(): void {
            IslaState.openSpotify();
        }

        function closeSpotify(): void {
            IslaState.closeSpotify();
        }
    }
}
