// The island's chat apps (WhatsApp, Slack, Discord, Telegram): the first entries of IslaAppList, each opening through IslaState's web app functions.

import QtQuick
import qs.services.state

// Typed QtObject for the same linter reason as IslaAppList.
QtObject {
    id: chat

    // IslaState, passed in by IslaAppList.
    required property var state

    readonly property list<QtObject> apps: [
        IslaApp {
            name: "WhatsApp"
            glyph: Theme.glyph.whatsapp
            icon: "whatsapp"
            shortcut: "Super+W"
            description: "Chats in the island"
            keywords: ["chat", "messages"]
            unread: chat.state.whatsappUnread
            running: chat.state.whatsappRunning
            webApp: "whatsapp"
            onOpenRequested: screen => chat.state.openWebApp("whatsapp", screen)
            onQuitRequested: chat.state.quitWebApp("whatsapp")
        },
        IslaApp {
            name: "Slack"
            glyph: Theme.glyph.slack
            icon: "slack"
            shortcut: "Super+A"
            description: "Workspaces in the island"
            keywords: ["chat", "messages", "work"]
            unread: chat.state.slackUnread
            running: chat.state.slackRunning
            webApp: "slack"
            onOpenRequested: screen => chat.state.openWebApp("slack", screen)
            onQuitRequested: chat.state.quitWebApp("slack")
        },
        IslaApp {
            name: "Discord"
            glyph: Theme.glyph.discord
            icon: "discord"
            shortcut: "Super+G"
            description: "Servers and friends in the island"
            keywords: ["chat", "messages", "voice", "games"]
            unread: chat.state.discordUnread
            running: chat.state.discordRunning
            webApp: "discord"
            onOpenRequested: screen => chat.state.openWebApp("discord", screen)
            onQuitRequested: chat.state.quitWebApp("discord")
        },
        IslaApp {
            name: "Telegram"
            glyph: Theme.glyph.telegram
            icon: "telegram"
            shortcut: "Super+T"
            description: "Chats and channels in the island"
            keywords: ["chat", "messages", "channels"]
            unread: chat.state.telegramUnread
            running: chat.state.telegramRunning
            webApp: "telegram"
            onOpenRequested: screen => chat.state.openWebApp("telegram", screen)
            onQuitRequested: chat.state.quitWebApp("telegram")
        }
    ]
}
