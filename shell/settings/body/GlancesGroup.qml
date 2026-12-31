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

    label: qsTrId("settings.glancesGroup.glances")

    SettingRow {
        nixKey: "sync" // i18n: not text
        title: qsTrId("settings.glancesGroup.glancesOnMonitors")

        Segmented {
            label: qsTrId("settings.glancesGroup.glancesOnMonitors")
            options: [["monitor", qsTrId("settings.glancesGroup.eachItsOwn")], ["sync", qsTrId("settings.glancesGroup.synced")]]
            current: IslaState.sync
            onPicked: value => group.set("sync", value)
        }
    }
    SettingRow {
        nixKey: "glancePill" // i18n: not text
        title: qsTrId("settings.glancesGroup.whichGlancesShow")
        sub: qsTrId("settings.glancesGroup.orderAndWhichOnesShow")

        Chip {
            interactive: true
            glyph: String.fromCodePoint(0xF03EB)
            text: qsTrId("settings.glancesGroup.edit")
            onClicked: group.editRequested()
        }
    }
    SettingRow {
        nixKey: "showPlaying" // i18n: not text
        title: qsTrId("settings.glancesGroup.showWhatIsPlaying")
        sub: qsTrId("settings.glancesGroup.titlesArtistsAndArtworkIn")

        Toggle {
            label: qsTrId("settings.glancesGroup.showWhatIsPlaying")
            checked: IslaState.showPlaying
            onToggled: value => group.set("showPlaying", value)
        }
    }
    SettingRow {
        off: !IslaState.showPlaying
        nixKey: "trackPeek" // i18n: not text
        title: qsTrId("settings.glancesGroup.peekAtTheTrackOn")

        Toggle {
            label: qsTrId("settings.glancesGroup.peekAtTheTrackOn")
            available: IslaState.showPlaying
            checked: IslaState.trackPeek
            onToggled: value => group.set("trackPeek", value)
        }
    }
    SettingRow {
        byNix: IslaState.nixSets("spotifyEnabled") || IslaState.appsOffByNix.includes("spotify") // i18n: not text
        title: "Spotify" // i18n: not text
        sub: qsTrId("settings.glancesGroup.showWhatPlaysWithIts")

        Toggle {
            label: "Spotify" // i18n: not text
            checked: IslaState.spotifyEnabled
            onToggled: value => group.set("spotifyEnabled", value)
        }
    }
    SettingRow {
        byNix: IslaState.nixSets("slackRestyle") || IslaState.appsOriginalByNix.includes("slack") // i18n: not text
        title: qsTrId("settings.glancesGroup.slackInIslasLook")
        sub: qsTrId("settings.glancesGroup.messagesArriveAsIslaNotifications")

        Toggle {
            label: qsTrId("settings.glancesGroup.slackInIslasLook")
            checked: IslaState.appsRestyle.slack
            onToggled: value => group.set("slackRestyle", value)
        }
    }
}
