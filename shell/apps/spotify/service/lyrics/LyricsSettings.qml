// The lyric strip setting: { lyric_strip } in $XDG_STATE_HOME/isla/spotify-lyrics.json, in memory only in mock mode.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

Scope {
    id: root

    required property bool mock
    property alias lyricStrip: data.lyric_strip

    JsonAdapter {
        id: data

        property bool lyric_strip: true
    }

    SettingsFile {
        dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/isla" // i18n: not text
        path: root.mock ? "" : dir + "/spotify-lyrics.json"
        adapter: root.mock ? null : data
    }
}
