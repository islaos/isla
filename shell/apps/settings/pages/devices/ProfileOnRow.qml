// On the Mouse and Headset pages while a game has a profile on: which one, for which game, and a way to Settings > Games.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.games
import qs.services.profiles
import qs.services.state

// `view` is the page's host. Its button is one keyboard stop while the row
// is visible (`section`).
Group {
    id: row

    required property var view
    readonly property var section: view.keys.group("profileOn", visible ? 1 : 0, 1, () => view.openSettings("games"))

    visible: GameProfiles.active !== null

    InfoRow {
        glyph: Theme.glyph.gamepad
        glyphColor: Theme.accent
        title: qsTrId("settings.gamesPage.profileIsOn").arg(GameProfiles.active?.name ?? "")
        sub: qsTrId("settings.gamesPage.valuesComeBack").arg(Games.running[Games.running.length - 1]?.name ?? "")
        wrapsSub: true

        PillButton {
            small: true
            text: qsTrId("settings.gamesPage.games")
            focused: row.view.keys.indexIn("profileOn") === 0
            onClicked: row.view.openSettings("games")
        }
    }
}
