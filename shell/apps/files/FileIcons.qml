pragma Singleton

// Nerd Font glyphs for file kinds, places and actions, and the tint each file kind gets.

import QtQuick
import Quickshell
import qs.services.state
import "file-glyphs.js" as Glyphs

// Material Design glyphs (Nerd Font, Theme.iconFont) for file kinds, places
// and actions, and the tint each file kind's glyph gets on the theme.
Singleton {
    readonly property var kinds: Glyphs.kinds

    // Each kind's glyph color: a theme token, as in the mock's KindIcon
    // (folder accent, picture and archive warning, video and audio
    // attention, PDF danger, spreadsheet and program success), so both
    // themes keep their contrast without a second palette.
    readonly property var tints: ({
            "folder": Theme.accent,
            "image": Theme.warning,
            "video": Theme.attention,
            "audio": Theme.attention,
            "pdf": Theme.danger,
            "text": Theme.inkDim,
            "code": Theme.success,
            "archive": Theme.warning,
            "document": Theme.accent,
            "spreadsheet": Theme.success,
            "presentation": Theme.warning,
            "font": Theme.inkDim,
            "executable": Theme.success,
            "other": Theme.inkDim
        })

    readonly property var places: Glyphs.places

    readonly property string back: Glyphs.actions.back
    readonly property string forward: Glyphs.actions.forward
    readonly property string up: Glyphs.actions.up
    readonly property string list: Glyphs.actions.list
    readonly property string grid: Glyphs.actions.grid
    readonly property string newFolder: Glyphs.actions.newFolder
    readonly property string newFile: Glyphs.actions.newFile
    readonly property string more: Glyphs.actions.more
    readonly property string search: Glyphs.actions.search
    readonly property string copy: Glyphs.actions.copy
    readonly property string cut: Glyphs.actions.cut
    readonly property string paste: Glyphs.actions.paste
    readonly property string rename: Glyphs.actions.rename
    readonly property string trash: Glyphs.actions.trash
    readonly property string deleteForever: Glyphs.actions.deleteForever
    readonly property string restore: Glyphs.actions.restore
    readonly property string open: Glyphs.actions.open
    readonly property string link: Glyphs.actions.link
    readonly property string info: Glyphs.actions.info
    readonly property string check: Glyphs.actions.check
    readonly property string close: Glyphs.actions.close
    readonly property string chevron: Glyphs.actions.chevron
    readonly property string chevronDown: Glyphs.actions.chevronDown
    readonly property string sortUp: Glyphs.actions.sortUp
    readonly property string sortDown: Glyphs.actions.sortDown
    readonly property string attach: Glyphs.actions.attach
    readonly property string share: Glyphs.actions.share
    readonly property string eject: Glyphs.actions.eject
    readonly property string printer: Glyphs.actions.printer
    readonly property string scan: Glyphs.actions.scan
    readonly property string shelf: Glyphs.actions.shelf
    readonly property string filter: Glyphs.actions.filter
    readonly property string play: Glyphs.actions.play
    readonly property string pause: Glyphs.actions.pause
    readonly property string eye: Glyphs.actions.eye
    readonly property string eyeOff: Glyphs.actions.eyeOff
    readonly property string move: Glyphs.actions.move
    readonly property string cancel: Glyphs.actions.cancel
    readonly property string refresh: Glyphs.actions.refresh
    readonly property string plus: Glyphs.actions.plus
    readonly property string minus: Glyphs.actions.minus
    readonly property string folderOpen: Glyphs.actions.folderOpen
    readonly property string bookmarkAdd: Glyphs.actions.bookmarkAdd
    readonly property string bookmarkRemove: Glyphs.actions.bookmarkRemove
    readonly property string gdrive: Glyphs.actions.gdrive
    readonly property string cloudCheck: Glyphs.actions.cloudCheck
    readonly property string cloudUp: Glyphs.actions.cloudUp
    readonly property string cloudOff: Glyphs.actions.cloudOff
    readonly property string wifiOff: Glyphs.actions.wifiOff
    readonly property string timerSand: Glyphs.actions.timerSand
    readonly property string alertCircle: Glyphs.actions.alertCircle
    readonly property string key: Glyphs.actions.key
    readonly property string login: Glyphs.actions.login
    readonly property string folderSync: Glyphs.actions.folderSync
    readonly property string backup: Glyphs.actions.backup
    readonly property string calendarClock: Glyphs.actions.calendarClock
    readonly property string stop: Glyphs.actions.stop
    readonly property string web: Glyphs.actions.web
    readonly property string google: Glyphs.actions.google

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
