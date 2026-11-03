pragma Singleton

// Nerd Font glyphs for file kinds, places and actions, and the tint each file kind gets.

import QtQuick
import Quickshell
import qs.services.state

// Material Design glyphs (Nerd Font, Theme.iconFont) for file kinds, places
// and actions, and the tint each file kind's glyph gets on the theme.
Singleton {
    function g(code) {
        return String.fromCodePoint(code);
    }

    readonly property var kinds: ({
            "folder": g(0xF024B),
            "image": g(0xF021F),
            "video": g(0xF022B),
            "audio": g(0xF0223),
            "pdf": g(0xF0226),
            "text": g(0xF09EE),
            "code": g(0xF022E),
            "archive": g(0xF05C4),
            "document": g(0xF022C),
            "spreadsheet": g(0xF021B),
            "presentation": g(0xF0227),
            "font": g(0xF06D6),
            "executable": g(0xF018D),
            "other": g(0xF0214)
        })

    // Each kind's hue, as drawn on black.
    readonly property var hues: ({
            "folder": "#9db8e0",
            "image": "#e8a26b",
            "video": "#c99cf0",
            "audio": "#d8a0e8",
            "pdf": "#ef7a6e",
            "text": "#cfcfcf",
            "code": "#8fd0b0",
            "archive": "#e3c060",
            "document": "#7fa8f0",
            "spreadsheet": "#6cc58a",
            "presentation": "#f0a050",
            "font": "#cfcfcf",
            "executable": "#a0d070",
            "other": "#bdbdbd"
        })

    // The hues as glyph colors on the active theme: each moved toward the
    // ink, keeping its hue, until it holds 3:1 on every surface a file
    // sits on (a light sheet darkens them, a dark one keeps them as is).
    readonly property var tints: {
        const out = {};
        for (const name of Object.keys(hues))
            out[name] = Theme.legibleTint(hues[name], 3);
        return out;
    }

    readonly property var places: ({
            "home": g(0xF02DC),
            "recent": g(0xF0150),
            "desktop": g(0xF07C0),
            "documents": g(0xF0219),
            "downloads": g(0xF01DA),
            "music": g(0xF075A),
            "pictures": g(0xF02E9),
            "screenshots": g(0xF0E51),
            "videos": g(0xF0FCE),
            "public": g(0xF0870),
            "templates": g(0xF0214),
            "folder": g(0xF024B),
            "trash": g(0xF0A7A),
            "usb": g(0xF129E),
            "drive": g(0xF02CA),
            "network": g(0xF0870),
            "scanner": g(0xF06AB),
            "shelf": g(0xF1296),
            "cloud": g(0xF02B6)
        })

    readonly property string back: g(0xF004D)
    readonly property string forward: g(0xF0054)
    readonly property string up: g(0xF005D)
    readonly property string list: g(0xF0572)
    readonly property string grid: g(0xF0570)
    readonly property string newFolder: g(0xF0257)
    readonly property string newFile: g(0xF0752)
    readonly property string more: g(0xF01D9)
    readonly property string search: g(0xF0349)
    readonly property string copy: g(0xF018F)
    readonly property string cut: g(0xF0190)
    readonly property string paste: g(0xF0192)
    readonly property string rename: g(0xF03EB)
    readonly property string trash: g(0xF0A7A)
    readonly property string deleteForever: g(0xF05E8)
    readonly property string restore: g(0xF099B)
    readonly property string open: g(0xF03CC)
    readonly property string link: g(0xF0339)
    readonly property string info: g(0xF02FD)
    readonly property string check: g(0xF012C)
    readonly property string close: g(0xF0156)
    readonly property string chevron: g(0xF0142)
    readonly property string chevronDown: g(0xF0140)
    readonly property string sortUp: g(0xF04BC)
    readonly property string sortDown: g(0xF04BD)
    readonly property string attach: g(0xF03E2)
    readonly property string share: g(0xF0497)
    readonly property string eject: g(0xF01EA)
    readonly property string printer: g(0xF042A)
    readonly property string scan: g(0xF06AB)
    readonly property string shelf: g(0xF1296)
    readonly property string filter: g(0xF0236)
    readonly property string play: g(0xF040A)
    readonly property string pause: g(0xF03E4)
    readonly property string eye: g(0xF0208)
    readonly property string eyeOff: g(0xF0209)
    readonly property string move: g(0xF0252)
    readonly property string cancel: g(0xF073A)
    readonly property string refresh: g(0xF0450)
    readonly property string plus: g(0xF0415)
    readonly property string minus: g(0xF0374)
    readonly property string folderOpen: g(0xF0770)
    readonly property string bookmarkAdd: g(0xF00C5)
    readonly property string bookmarkRemove: g(0xF00C6)
    readonly property string gdrive: g(0xF02B6)
    readonly property string cloudCheck: g(0xF0160)
    readonly property string cloudUp: g(0xF0167)
    readonly property string cloudOff: g(0xF0164)
    readonly property string wifiOff: g(0xF05AA)
    readonly property string timerSand: g(0xF051F)
    readonly property string alertCircle: g(0xF0028)
    readonly property string key: g(0xF030B)
    readonly property string login: g(0xF0342)
    readonly property string folderSync: g(0xF0D0B)
    readonly property string backup: g(0xF006F)
    readonly property string calendarClock: g(0xF00F0)
    readonly property string stop: g(0xF04DB)
    readonly property string web: g(0xF059F)
    readonly property string google: g(0xF02AD)

    function kind(entry) {
        return kinds[entry && entry.kind] || kinds.other;
    }

    function tint(entry) {
        return tints[entry && entry.kind] || tints.other;
    }

    function place(icon) {
        return places[icon] || places.drive;
    }
}
