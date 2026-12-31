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
            description: qsTrId("state.islaChatApps.chatsInTheIsland")
            keywords: ["chat", "messages", qsTrId("state.islaChatApps.chatMessages")]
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
            description: qsTrId("state.islaChatApps.workspacesInTheIsland")
            keywords: ["chat", "messages", "work", qsTrId("state.islaChatApps.chatMessagesWork")]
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
            description: qsTrId("state.islaChatApps.serversAndFriendsInThe")
            keywords: ["chat", "messages", "voice", "games", qsTrId("state.islaChatApps.chatMessagesVoiceGames")]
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
            description: qsTrId("state.islaChatApps.chatsAndChannelsInThe")
            keywords: ["chat", "messages", "channels", qsTrId("state.islaChatApps.chatMessagesChannels")]
            unread: chat.state.telegramUnread
            running: chat.state.telegramRunning
            webApp: "telegram"
            onOpenRequested: screen => chat.state.openWebApp("telegram", screen)
            onQuitRequested: chat.state.quitWebApp("telegram")
        }
    ]
}
