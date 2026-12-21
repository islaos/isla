// What only the live ISO session adds to the shell: the welcome, the Install islaOS button and the installer's theme snapshot.
import QtQuick
import Quickshell

// Active only while Live.enabled (ISLA_LIVE_INSTALLER is set).
LazyLoader {
    active: Live.enabled

    Scope {
        InstallerTheme {}

        Variants {
            model: Quickshell.screens

            delegate: LiveWelcome {}
        }

        Variants {
            model: Quickshell.screens

            delegate: LiveInstallButton {}
        }
    }
}
