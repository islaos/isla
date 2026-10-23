// The island's own apps (IslaState.apps): their dock buttons and launcher results, each opening through IslaState.

import QtQuick

// Adding an app is adding an entry here. Typed QtObject because the linter
// loses `list<IslaApp>` when it also lints IslaApp.qml.
QtObject {
    id: list

    // IslaState, which owns this list (passed in: a singleton cannot name
    // itself while it is being built).
    required property var state

    readonly property list<QtObject> apps: [
        IslaApp {
            name: "WhatsApp"
            glyph: Theme.glyph.whatsapp
            icon: "whatsapp"
            shortcut: "Super+W"
            description: "Chats in the island"
            keywords: ["chat", "messages"]
            unread: list.state.whatsappUnread
            running: list.state.whatsappRunning
            webApp: "whatsapp"
            onOpenRequested: screen => list.state.openWhatsApp(screen)
            onQuitRequested: list.state.quitWhatsApp()
        },
        IslaApp {
            name: "Slack"
            glyph: Theme.glyph.slack
            icon: "slack"
            shortcut: "Super+A"
            description: "Workspaces in the island"
            keywords: ["chat", "messages", "work"]
            unread: list.state.slackUnread
            running: list.state.slackRunning
            webApp: "slack"
            onOpenRequested: screen => list.state.openSlack(screen)
            onQuitRequested: list.state.quitSlack()
        },
        IslaApp {
            name: "Spotify"
            glyph: Theme.glyph.spotify
            icon: "spotify"
            shortcut: "Super+S"
            description: "Music in the island"
            keywords: ["music", "player"]
            running: list.state.spotifyRunning
            onOpenRequested: screen => list.state.openSpotify(screen)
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
            shortcut: "Super+Alt+C"
            description: "Agenda, week and month"
            keywords: ["calendar", "events", "meetings", "agenda"]
            onOpenRequested: screen => list.state.openCalendar(screen)
        }
    ]
}
