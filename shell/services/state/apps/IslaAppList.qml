// The island's own apps (IslaState.apps): their dock buttons and launcher results, each opening through IslaState or its app's singleton.

import QtQuick
import qs.services.state

// Adding an app is adding an entry here. Typed QtObject because the linter
// loses `list<IslaApp>` when it also lints IslaApp.qml.
QtObject {
    id: list

    // IslaState, which owns this list (passed in: a singleton cannot name
    // itself while it is being built).
    required property var state

    readonly property IslaChatApps chat: IslaChatApps {
        state: list.state
    }

    // The chat apps first, then the island's own, in the hub's order.
    readonly property var apps: Array.from(chat.apps).concat(Array.from(own))

    readonly property list<QtObject> own: [
        IslaApp {
            name: "Spotify"
            glyph: Theme.glyph.spotify
            icon: "spotify"
            shortcut: "Super+S"
            description: "Music in the island"
            keywords: ["music", "player"]
            running: list.state.spotifyRunning
            available: list.state.spotifyEnabled
            onOpenRequested: screen => list.state.openSpotify(screen)
        },
        IslaApp {
            name: "YouTube Music"
            glyph: Theme.glyph.ytmusic
            icon: "youtube-music"
            shortcut: "Super+Y"
            description: "Music in the island, without the videos"
            keywords: ["music", "player", "youtube", "songs"]
            running: list.state.ytmusicRunning
            webApp: "ytmusic"
            onOpenRequested: screen => list.state.openWebApp("ytmusic", screen)
            onQuitRequested: list.state.quitWebApp("ytmusic")
        },
        IslaApp {
            name: "Files"
            glyph: String.fromCodePoint(0xF024B)
            icon: "org.gnome.Nautilus"
            shortcut: "Super+E"
            description: "Browse, search and print files"
            keywords: ["files", "folders", "documents"]
            onOpenRequested: screen => list.state.openFiles(screen)
        },
        IslaApp {
            name: "Calendar"
            // nf-md-calendar: the icon theme has no calendar tile.
            glyph: String.fromCodePoint(0xF00ED)
            shortcut: "Super+Shift+C"
            description: "Agenda, week and month"
            keywords: ["calendar", "events", "meetings", "agenda"]
            onOpenRequested: screen => list.state.openCalendar(screen)
        },
        IslaApp {
            name: "Mail"
            glyph: Theme.glyph.mail
            shortcut: "Super+Shift+M"
            description: "Gmail: read, triage and reply"
            keywords: ["mail", "email", "gmail", "inbox", "messages"]
            // The watched unread (docs/mail/README.md): what banners would show.
            unread: list.state.mailUnread
            onOpenRequested: screen => list.state.openMail(screen, null)
        },
        IslaApp {
            name: "Keychron Launcher"
            glyph: Theme.glyph.keyboard
            icon: "keychron"
            description: "Keychron keyboard settings, in Chrome for WebHID"
            keywords: ["keyboard", "keychron", "keymap", "macros", "lighting", "teclado"]
            // The host's Chrome web app: Isla's own pages cannot reach the
            // keyboard, QtWebEngine has no WebHID device chooser.
            desktopEntry: "webapp-keychron"
            onOpenRequested: list.state.focusOrLaunch(entry)
        },
        IslaApp {
            name: "Settings"
            glyph: Theme.glyph.appCog
            shortcut: "Super+Shift+,"
            description: "Network, sound, displays, appearance and more"
            keywords: ["settings", "preferences", "system", "control", "displays", "keyboard", "location", "privacy", "about"]
            inHub: false
            onOpenRequested: screen => SettingsApp.open(screen, "")
        }
    ]
}
