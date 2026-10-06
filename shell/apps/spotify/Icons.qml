pragma Singleton

// Nerd Font glyphs for the Spotify views.

import QtQuick
import Quickshell

// Material Design glyphs (shipped in every Nerd Font) for the Spotify views.
Singleton {
    readonly property string play: String.fromCodePoint(0xF040A)
    readonly property string pause: String.fromCodePoint(0xF03E4)
    readonly property string next: String.fromCodePoint(0xF04AD)
    readonly property string previous: String.fromCodePoint(0xF04AE)
    readonly property string shuffle: String.fromCodePoint(0xF049D)
    readonly property string repeat: String.fromCodePoint(0xF0456)
    readonly property string repeatOnce: String.fromCodePoint(0xF0458)
    readonly property string heart: String.fromCodePoint(0xF02D1)
    readonly property string heartOutline: String.fromCodePoint(0xF02D5)
    readonly property string spotify: String.fromCodePoint(0xF04C7)
    readonly property string note: String.fromCodePoint(0xF0387)
    readonly property string album: String.fromCodePoint(0xF0025)
    readonly property string artist: String.fromCodePoint(0xF0803)
    readonly property string playlist: String.fromCodePoint(0xF0CB8)
    readonly property string speaker: String.fromCodePoint(0xF04C3)
    readonly property string phone: String.fromCodePoint(0xF011C)
    readonly property string computer: String.fromCodePoint(0xF0379)
    readonly property string back: String.fromCodePoint(0xF0141)
    readonly property string open: String.fromCodePoint(0xF0142)
    readonly property string queue: String.fromCodePoint(0xF0411)
    readonly property string alert: String.fromCodePoint(0xF05D6)
    readonly property string external: String.fromCodePoint(0xF03CC)
    readonly property string search: String.fromCodePoint(0xF0349)
    readonly property string enter: String.fromCodePoint(0xF0311)
    readonly property string volumeHigh: String.fromCodePoint(0xF057E)
    readonly property string volumeMedium: String.fromCodePoint(0xF0580)
    readonly property string volumeLow: String.fromCodePoint(0xF057F)
    readonly property string volumeOff: String.fromCodePoint(0xF0581)
    readonly property string info: String.fromCodePoint(0xF02FD)

    // Player glyphs (player area).
    readonly property string television: String.fromCodePoint(0xF0502)
    readonly property string castConnected: String.fromCodePoint(0xF0119)
    readonly property string speakerOff: String.fromCodePoint(0xF04C4)
    readonly property string chevronDown: String.fromCodePoint(0xF0140)
    readonly property string bookmark: String.fromCodePoint(0xF00C0)
    readonly property string bookmarkOutline: String.fromCodePoint(0xF00C3)
    readonly property string rewind15: String.fromCodePoint(0xF1946)
    readonly property string forward30: String.fromCodePoint(0xF0D06)
    readonly property string microphone: String.fromCodePoint(0xF036E)
    readonly property string expand: String.fromCodePoint(0xF0616)

    // Lyrics glyphs (lyrics area).
    readonly property string lyricsMicrophone: String.fromCodePoint(0xF036E)
    readonly property string lyricsBack: String.fromCodePoint(0xF0140)
    readonly property string lyricsFollow: String.fromCodePoint(0xF0045)
    readonly property string lyricsExpand: String.fromCodePoint(0xF0616)
    readonly property string lyricsOffline: String.fromCodePoint(0xF05AA)
    readonly property string lyricsMissing: String.fromCodePoint(0xF0EAD)
    readonly property string lyricsEpisode: String.fromCodePoint(0xF0994)

    // Browse glyphs (browse area).
    readonly property string clearField: String.fromCodePoint(0xF0159)
    readonly property string close: String.fromCodePoint(0xF0156)
    readonly property string noResults: String.fromCodePoint(0xF0980)
    readonly property string lock: String.fromCodePoint(0xF0341)
    readonly property string history: String.fromCodePoint(0xF02DA)
    readonly property string dragHandle: String.fromCodePoint(0xF01DD)
    readonly property string queued: String.fromCodePoint(0xF05C7)
    readonly property string podcast: String.fromCodePoint(0xF0994)

    // Queue, device and state glyphs (queue and devices area).
    readonly property string wifiOff: String.fromCodePoint(0xF05AA)
    readonly property string crown: String.fromCodePoint(0xF01A5)
    readonly property string speakerOff: String.fromCodePoint(0xF04C4)
    readonly property string castConnected: String.fromCodePoint(0xF0119)
    readonly property string television: String.fromCodePoint(0xF0502)
    readonly property string playlistPlus: String.fromCodePoint(0xF0412)
    readonly property string playlistRemove: String.fromCodePoint(0xF0413)
    readonly property string timerSand: String.fromCodePoint(0xF051F)
    readonly property string lockOutline: String.fromCodePoint(0xF0341)
    readonly property string check: String.fromCodePoint(0xF012C)
    readonly property string undo: String.fromCodePoint(0xF054C)

    function forDevice(type) {
        return type === "Smartphone" || type === "Tablet" ? phone : type === "Computer" ? computer : speaker;
    }

    function forKind(kind) {
        return kind === "album" ? album : kind === "artist" ? artist : kind === "playlist" ? playlist : note;
    }
}
