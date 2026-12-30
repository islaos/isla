pragma Singleton

// The desktop's light or dark preference (the freedesktop portal's color-scheme), for Automatic when colors.json is absent.

import QtQuick
import Quickshell
import Quickshell.Io

// The palette writer's light and dark toggle (Super+Shift+T) rewrites
// colors.json and the GNOME color-scheme, which the portal reports. Theme follows
// colors.json while it exists (ThemeRegistry.paletteLoaded); this is the
// fallback, so it only runs while there is no palette file.
Singleton {
    id: root

    // The portal's value: 0 no preference, 1 dark, 2 light.
    property int scheme: 0
    readonly property bool dark: scheme !== 2
    // Only read while there is no palette file to follow.
    readonly property bool active: !ThemeRegistry.paletteLoaded

    readonly property var portal: ["org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.Settings"]

    Process {
        id: read

        running: root.active
        command: ["busctl", "--user", "call", ...root.portal, "ReadOne", "ss", "org.freedesktop.appearance", "color-scheme"] // i18n: not text
        // "v u 1"
        stdout: SplitParser {
            onRead: line => {
                const m = /\bu (\d)/.exec(line);
                if (m)
                    root.scheme = Number(m[1]);
            }
        }
    }

    Process {
        running: root.active
        command: ["dbus-monitor", "--session", "type='signal',interface='org.freedesktop.portal.Settings',member='SettingChanged'"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("color-scheme") >= 0)
                    read.running = true;
            }
        }
    }
}
