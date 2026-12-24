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
            name: "WhatsApp" // i18n: not text
            glyph: Theme.glyph.whatsapp
            icon: "whatsapp"
            shortcut: chat.state.keyText("whatsapp")
            available: chat.state.appsEnabled.whatsapp
            description: qsTr("Chats in the island")
            keywords: ["chat", "messages", qsTr("chat messages")]
            unread: chat.state.whatsappUnread
            running: chat.state.whatsappRunning
            webApp: "whatsapp"
            onOpenRequested: screen => chat.state.openWebApp("whatsapp", screen)
            onQuitRequested: chat.state.quitWebApp("whatsapp")
        },
        IslaApp {
            name: "Slack" // i18n: not text
            glyph: Theme.glyph.slack
            icon: "slack"
            shortcut: chat.state.keyText("slack")
            available: chat.state.appsEnabled.slack
            description: qsTr("Workspaces in the island")
            keywords: ["chat", "messages", "work", qsTr("chat messages work")]
            unread: chat.state.slackUnread
            running: chat.state.slackRunning
            webApp: "slack"
            onOpenRequested: screen => chat.state.openWebApp("slack", screen)
            onQuitRequested: chat.state.quitWebApp("slack")
        },
        IslaApp {
            name: "Discord" // i18n: not text
            glyph: Theme.glyph.discord
            icon: "discord"
            shortcut: chat.state.keyText("discord")
            available: chat.state.appsEnabled.discord
            description: qsTr("Servers and friends in the island")
            keywords: ["chat", "messages", "voice", "games", qsTr("chat messages voice games")]
            unread: chat.state.discordUnread
            running: chat.state.discordRunning
            webApp: "discord"
            onOpenRequested: screen => chat.state.openWebApp("discord", screen)
            onQuitRequested: chat.state.quitWebApp("discord")
        },
        IslaApp {
            name: "Telegram" // i18n: not text
            glyph: Theme.glyph.telegram
            icon: "telegram"
            shortcut: chat.state.keyText("telegram")
            available: chat.state.appsEnabled.telegram
            description: qsTr("Chats and channels in the island")
            keywords: ["chat", "messages", "channels", qsTr("chat messages channels")]
            unread: chat.state.telegramUnread
            running: chat.state.telegramRunning
            webApp: "telegram"
            onOpenRequested: screen => chat.state.openWebApp("telegram", screen)
            onQuitRequested: chat.state.quitWebApp("telegram")
        }
    ]
}
