pragma Singleton

// Isla icon theme lookups for apps that do not name an icon (tray, notifications).

import QtQuick
import Quickshell

// Isla's own app icons (the "Isla" icon theme, ../isla-icons) for apps that
// do not name one. Desktop entries already do, so the launcher needs nothing
// here; tray items mostly send a pixmap or a status icon instead (Electron
// apps, Spotify's indicator, Solaar's battery, Sunshine), and notification
// senders often pass a raster copy of their icon as a file. NordVPN names
// its state icons, which the theme draws itself, so it has no label here.
Singleton {
    id: root

    // Lowercase labels to theme icon names: a tray item's id, title or
    // tooltip title, a notification's desktop entry or app name, a
    // process' name in the System card's top processes.
    readonly property var byLabel: ({
            "chrome": "google-chrome",
            "discord": "discord",
            "firefox": "firefox",
            "google chrome": "google-chrome" // i18n: not text
            ,
            "google-chrome": "google-chrome",
            "obsidian": "obsidian",
            "slack": "slack",
            "solaar": "solaar",
            "spotify": "spotify",
            "spotify-client": "spotify",
            "steam": "steam",
            "sunshine": "sunshine",
            "telegram": "telegram",
            "telegram-desktop": "telegram",
            "thunderbird": "thunderbird",
            "whatsapp": "whatsapp",
            "youtube music": "youtube-music" // i18n: not text
            ,
            "zed": "zed",
            "zed-editor": "zed"
        })

    // Icon URL for the first label that names an app, "" for none. A label
    // matches whole or by its first word ("Slack - 3 new items").
    function lookup(labels) {
        for (const label of labels) {
            if (!label)
                continue;
            const l = label.toLowerCase().trim();
            const name = byLabel[l] ?? byLabel[l.split(/\s/)[0]];
            const url = name ? Quickshell.iconPath(name, true) : "";
            if (url)
                return url;
        }
        return "";
    }

    function tray(item) {
        return lookup([item.id, item.title, item.tooltipTitle]) || item.icon;
    }

    // An app's name and icon URL from a window class (its Wayland app id),
    // through the desktop entries. With no entry the class names it: its
    // last reverse-DNS word ("dev.zed.Zed" is Zed), for the icon too.
    // Each class is looked up once: a theme lookup that finds nothing
    // walks the theme's directories (about 0.5 ms, three per class), and
    // an overview tile, a switcher thumb or a share picker row asks as it
    // is built, one per window. The answers go when the entries change.
    function forClass(klass) {
        const known = named[klass];
        if (known)
            return known;
        const entry = klass ? DesktopEntries.heuristicLookup(klass) : null;
        const word = klass.substring(klass.lastIndexOf(".") + 1);
        const icon = name => name ? Quickshell.iconPath(name, true) : "";
        const found = {
            app: entry ? entry.name : word.charAt(0).toUpperCase() + word.slice(1),
            icon: icon(entry ? entry.icon : "") || icon(klass) || icon(word.toLowerCase()) || lookup([klass, word])
        };
        named[klass] = found;
        return found;
    }

    // forClass's answers by class, filled in place (no binding reruns as
    // it fills); replaced, so every caller asks again, when the desktop
    // entries change.
    property var named: ({})

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.named = {};
        }
    }
}
