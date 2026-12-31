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
            name: "Spotify" // i18n: not text
            glyph: Theme.glyph.spotify
            icon: "spotify"
            shortcut: list.state.keyText("spotify")
            available: list.state.appsEnabled.spotify
            description: qsTrId("state.islaAppList.musicInTheIsland")
            keywords: ["music", "player", qsTrId("state.islaAppList.musicPlayer")]
            running: list.state.spotifyRunning
            onOpenRequested: screen => list.state.openSpotify(screen)
        },
        IslaApp {
            name: "YouTube Music" // i18n: not text
            glyph: Theme.glyph.ytmusic
            icon: "youtube-music"
            shortcut: list.state.keyText("ytmusic")
            available: list.state.appsEnabled.ytmusic
            description: qsTrId("state.islaAppList.musicInTheIslandWithout")
            keywords: ["music", "player", "youtube", "songs", qsTrId("state.islaAppList.musicPlayerSongs")]
            running: list.state.ytmusicRunning
            webApp: "ytmusic"
            onOpenRequested: screen => list.state.openWebApp("ytmusic", screen)
            onQuitRequested: list.state.quitWebApp("ytmusic")
        },
        IslaApp {
            name: "Files" // i18n: not text
            title: qsTrId("state.islaAppList.files")
            glyph: String.fromCodePoint(0xF024B)
            icon: "org.gnome.Nautilus"
            shortcut: list.state.keyText("files")
            available: list.state.appsEnabled.files
            description: qsTrId("state.islaAppList.browseSearchAndPrintFiles")
            keywords: ["files", "folders", "documents", qsTrId("state.islaAppList.filesFoldersDocuments")]
            onOpenRequested: screen => list.state.openFiles(screen)
        },
        IslaApp {
            name: "Calendar" // i18n: not text
            title: qsTrId("state.islaAppList.calendar")
            // nf-md-calendar: the icon theme has no calendar tile.
            glyph: String.fromCodePoint(0xF00ED)
            shortcut: list.state.keyText("calendar")
            available: list.state.appsEnabled.calendar
            description: qsTrId("state.islaAppList.agendaWeekAndMonth")
            keywords: ["calendar", "events", "meetings", "agenda", qsTrId("state.islaAppList.calendarEventsMeetingsAgenda")]
            onOpenRequested: screen => list.state.openCalendar(screen)
        },
        IslaApp {
            name: "Mail" // i18n: not text
            title: qsTrId("state.islaAppList.mail")
            glyph: Theme.glyph.mail
            shortcut: list.state.keyText("mail")
            available: list.state.appsEnabled.mail
            description: qsTrId("state.islaAppList.gmailReadTriageAndReply")
            keywords: ["mail", "email", "gmail", "inbox", "messages", qsTrId("state.islaAppList.mailEmailInboxMessages")]
            // The watched unread (docs/mail/README.md): what banners would show.
            unread: list.state.mailUnread
            onOpenRequested: screen => list.state.openMail(screen, null)
        },
        IslaApp {
            name: "Keychron Launcher" // i18n: not text
            glyph: Theme.glyph.keyboard
            icon: "keychron"
            description: qsTrId("state.islaAppList.keychronKeyboardSettingsInChrome")
            keywords: ["keyboard", "keychron", "keymap", "macros", "lighting", "teclado", qsTrId("state.islaAppList.keyboardKeymapMacrosLighting")]
            // The host's Chrome web app: Isla's own pages cannot reach the
            // keyboard, QtWebEngine has no WebHID device chooser.
            desktopEntry: "webapp-keychron"
            onOpenRequested: list.state.focusOrLaunch(entry)
        },
        IslaApp {
            name: "Settings" // i18n: not text
            title: qsTrId("state.islaAppList.settings")
            glyph: Theme.glyph.appCog
            shortcut: list.state.keyText("settings")
            description: qsTrId("state.islaAppList.networkSoundDisplaysAppearanceAnd")
            keywords: ["settings", "preferences", "system", "control", "displays", "keyboard", "location", "privacy", "about", qsTrId("state.islaAppList.settingsPreferencesSystemControlDisplays")]
            inHub: false
            onOpenRequested: screen => SettingsApp.open(screen, "")
        }
    ]
}
