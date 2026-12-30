pragma ComponentBehavior: Bound

// The Settings app's Apps: one switch per app the island can run, off for good where Nix turned it off.
import QtQuick
import qs.control
import qs.control.parts
import qs.services.state

// Below, the look of the apps that are websites: Isla's, or the site's own.
// An app turned off leaves the launcher, the hub, the glances and Features
// and is quit; its login data stays. One Nix turned off (modules.isla.apps)
// shows its switch off and disabled.
ControlPage {
    id: page

    // [{ id, name, glyph, line }]; names are brands but Files, Calendar and Mail.
    readonly property var apps: [
        {
            id: "whatsapp",
            // i18n: not text
            name: "WhatsApp",
            glyph: Theme.glyph.whatsapp,
            line: qsTr("Chats in the island")
        },
        {
            id: "slack",
            // i18n: not text
            name: "Slack",
            glyph: Theme.glyph.slack,
            line: qsTr("Workspaces in the island")
        },
        {
            id: "discord",
            // i18n: not text
            name: "Discord",
            glyph: Theme.glyph.discord,
            line: qsTr("Servers and friends in the island")
        },
        {
            id: "telegram",
            // i18n: not text
            name: "Telegram",
            glyph: Theme.glyph.telegram,
            line: qsTr("Chats and channels in the island")
        },
        {
            id: "spotify",
            // i18n: not text
            name: "Spotify",
            glyph: Theme.glyph.spotify,
            line: qsTr("Music in the island")
        },
        {
            id: "ytmusic",
            // i18n: not text
            name: "YouTube Music",
            glyph: Theme.glyph.ytmusic,
            line: qsTr("Music in the island, without the videos")
        },
        {
            id: "files",
            name: qsTr("Files"),
            glyph: Theme.glyph.folder,
            line: qsTr("Browse, search and print files")
        },
        {
            id: "calendar",
            name: qsTr("Calendar"),
            glyph: Theme.glyph.calendarToday,
            line: qsTr("Agenda, week and month")
        },
        {
            id: "mail",
            name: qsTr("Mail"),
            glyph: Theme.glyph.mail,
            line: qsTr("Gmail: read, triage and reply")
        }
    ]

    readonly property var sites: apps.filter(a => IslaState.siteApps.includes(a.id))

    sections: [view.keys.group("apps", page.apps.length, 1, i => (rows.itemAt(i) as SwitchRow).flip()), view.keys.group("look", page.sites.length, 1, i => (looks.itemAt(i) as SwitchRow).flip())]

    function byNix(id) {
        return IslaState.appsOffByNix.includes(id) || id === "spotify" && IslaState.nixSets("spotifyEnabled");
    }

    function lookByNix(id) {
        return IslaState.appsOriginalByNix.includes(id) || id === "slack" && IslaState.nixSets("slackRestyle");
    }

    // What the app is while on, what off means once switched off.
    function line(id) {
        if (id === "ytmusic" && IslaState.appsEnabled[id] && !IslaState.appsRestyle[id])
            return qsTr("Music in the island");
        if (IslaState.appsEnabled[id])
            return page.apps.find(a => a.id === id).line;
        return id === "files" ? qsTr("Hidden; file dialogs and folders still open in it") : qsTr("Off and quit; its login stays on disk");
    }

    Group {
        shown: page.shown
        delay: 80

        Repeater {
            id: rows

            model: page.apps

            SwitchRow {
                required property var modelData
                required property int index

                glyph: modelData.glyph
                title: modelData.name
                byNix: page.byNix(modelData.id)
                sub: page.line(modelData.id)
                checked: IslaState.appsEnabled[modelData.id]
                focused: page.view.keys.indexIn("apps") === index
                onToggled: value => IslaState.setAppOn(modelData.id, value)
            }
        }
    }

    Group {
        shown: page.shown
        delay: 120

        Caption {
            text: qsTr("Isla's look")
        }

        Repeater {
            id: looks

            model: page.sites

            SwitchRow {
                required property var modelData
                required property int index

                glyph: modelData.glyph
                title: modelData.name
                byNix: page.lookByNix(modelData.id)
                sub: checked ? qsTr("Redesigned for the island") : qsTr("The site as its maker draws it")
                checked: IslaState.appsRestyle[modelData.id]
                focused: page.view.keys.indexIn("look") === index
                onToggled: value => IslaState.setAppRestyle(modelData.id, value)
            }
        }
    }
}
