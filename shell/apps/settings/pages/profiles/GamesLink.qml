// Under the profiles: what the games use, with a way to Settings > Games, and what a profile leaves alone.
import QtQuick
import qs.apps.settings.parts
import qs.control.display
import qs.control.parts
import qs.services.profiles
import qs.services.state
import qs.ui

Column {
    id: link

    property bool shown: false
    property bool focused: false

    signal open

    width: parent ? parent.width : 0
    spacing: 12

    Group {
        shown: link.shown
        delay: 80

        InfoRow {
            glyph: Theme.glyph.gamepad
            title: qsTrId("settings.profilesPage.profilesForGames")
            sub: GameProfiles.fallback === "" ? qsTrId("settings.profilesPage.noneForEveryGame") : qsTrId("settings.profilesPage.forEveryGameUnless").arg(Profiles.find(GameProfiles.fallback).name)

            PillButton {
                small: true
                text: qsTrId("settings.profilesPage.setInGames")
                focused: link.focused
                onClicked: link.open()
            }
        }
    }

    Reveal {
        width: parent.width
        height: hint.implicitHeight
        shown: link.shown
        delay: 120

        Hint {
            id: hint

            text: qsTrId("settings.profilesPage.onlyWhatTheDevicesAnswer")
        }
    }
}
