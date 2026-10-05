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

        delegate: IslandWindow {}
    }

    // `qs -p <dir> ipc call island toggleLauncher`
    IpcHandler {
        target: "island"

        function toggleLauncher(): void {
            IslandState.toggleLauncher();
        }

        function openLauncher(): void {
            IslandState.openLauncher();
        }

        function closeLauncher(): void {
            IslandState.closeLauncher();
        }
    }
}
