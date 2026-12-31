pragma Singleton

// Starts apps and links detached, without the GPU pins only the island's own service carries.

import QtQuick
import Quickshell
import Quickshell.Io

// quickshell.service pins the island to NVIDIA's EGL vendor and Vulkan ICD
// (modules/home.nix), and every process the island starts inherits its
// environment. An app must not: with only NVIDIA's EGL vendor visible, one
// drawing through X11 (an AppImage's winit, for one) gets no EGL display and
// dies before its first window. Everything the island opens for the user (a
// desktop entry, a link, a folder, a settings panel) starts here instead,
// with the session's GPU choice. A Process, since Quickshell.execDetached
// rejects its object form (with `environment`) on this Qt.
Singleton {
    // Dropped from the app's environment (a null value unsets a variable).
    readonly property var unset: ({
            "__EGL_VENDOR_LIBRARY_FILENAMES": null,
            "VK_DRIVER_FILES": null // i18n: not text
        })

    Process {
        id: launcher
    }

    // `command` is an argv list, as for Quickshell.execDetached.
    function run(command) {
        launcher.environment = unset;
        launcher.command = command;
        launcher.startDetached();
    }

    // A link to the session's default handler (the browser, its profile
    // per account), as the web apps and the calendar open theirs.
    function openLink(url) {
        run(["xdg-open", String(url)]);
    }
}
