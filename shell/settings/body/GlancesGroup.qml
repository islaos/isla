// The Island page's "Glances" group: monitors, the glances' order (Edit), the track peek, Spotify and Slack.
import QtQuick
import qs.services.state
import qs.settings
import qs.ui

// Edit closes the app and opens the chips row on the pill
// (`editRequested`). Off, Isla's Spotify neither polls nor shows (media
// keys go to the MPRIS player); Slack off keeps its own look while the pill
// count, banner replies and huddles stay (SlackSources).
SettingsCard {
    id: group

    signal editRequested

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    label: qsTr("Glances")

    SettingRow {
        nixKey: "sync" // i18n: not text
        title: qsTr("Glances on monitors")

        Segmented {
            label: qsTr("Glances on monitors")
            options: [["monitor", qsTr("Each its own")], ["sync", qsTr("Synced")]]
            current: IslaState.sync
            onPicked: value => group.set("sync", value)
        }
    }
    SettingRow {
        nixKey: "glancePill" // i18n: not text
        title: qsTr("Which glances show")
        sub: qsTr("Order, and which ones show in the pill; holding the pill also edits")

        Chip {
            interactive: true
            glyph: String.fromCodePoint(0xF03EB)
            text: qsTr("Edit")
            onClicked: group.editRequested()
        }
    }
    SettingRow {
        nixKey: "showPlaying" // i18n: not text
        title: qsTr("Show what is playing")
        sub: qsTr("Titles, artists and artwork in the pill and on the lock screen")

        Toggle {
            label: qsTr("Show what is playing")
            checked: IslaState.showPlaying
            onToggled: value => group.set("showPlaying", value)
        }
    }
    SettingRow {
        off: !IslaState.showPlaying
        nixKey: "trackPeek" // i18n: not text
        title: qsTr("Peek at the track on song change")

        Toggle {
            label: qsTr("Peek at the track on song change")
            available: IslaState.showPlaying
            checked: IslaState.trackPeek
            onToggled: value => group.set("trackPeek", value)
        }
    }
    SettingRow {
        byNix: IslaState.nixSets("spotifyEnabled") || IslaState.appsOffByNix.includes("spotify") // i18n: not text
        title: "Spotify" // i18n: not text
        sub: qsTr("Show what plays, with its controls")

        Toggle {
            label: "Spotify" // i18n: not text
            checked: IslaState.spotifyEnabled
            onToggled: value => group.set("spotifyEnabled", value)
        }
    }
    SettingRow {
        byNix: IslaState.nixSets("slackRestyle") || IslaState.appsOriginalByNix.includes("slack") // i18n: not text
        title: qsTr("Slack in Isla's look")
        sub: qsTr("Messages arrive as Isla notifications")

        Toggle {
            label: qsTr("Slack in Isla's look")
            checked: IslaState.appsRestyle.slack
            onToggled: value => group.set("slackRestyle", value)
        }
    }
}
