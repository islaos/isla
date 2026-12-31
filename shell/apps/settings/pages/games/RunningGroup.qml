pragma ComponentBehavior: Bound

// The Games page's Running now: each game running from Steam with the limit it gets and where that comes from, whether its overlay is active, and a button to add or edit its exception.
import QtQuick
import qs.apps.settings.parts
import qs.control.display
import qs.control.parts
import qs.services.games
import qs.services.profiles
import qs.services.state
import "games.js" as Rules

// Games.running, which the helper scans only while the page watches. A
// game without MangoHud loaded started before Steam had it: it gets the
// settings once restarted. One keyboard stop per game (`focusAt`), its
// button; `exceptionWanted(game)` asks the page to add or show it.
Group {
    id: group

    property var settings
    property int focusAt: -1

    signal exceptionWanted(var game)

    Caption {
        text: qsTrId("settings.runningGroup.runningNow")
    }

    Hint {
        text: Games.running.length === 0 ? qsTrId("settings.runningGroup.noGameIsRunningGames") : ""
    }

    Repeater {
        model: Games.running

        delegate: InfoRow {
            id: row

            required property var modelData
            required property int index
            readonly property bool excepted: Rules.effective(group.settings, modelData).index >= 0

            glyph: Theme.glyph.gamepad
            glyphColor: modelData.mangohud ? Theme.ink : Theme.warning
            title: modelData.name
            readonly property var profile: GameProfiles.profileFor(modelData)

            sub: Rules.runningLine(group.settings, modelData) + (profile ? ". " + qsTrId("settings.gamesPage.namedProfile").arg(profile.name) : "")
            subColor: modelData.mangohud ? Theme.inkDim : Theme.warning

            PillButton {
                small: true
                text: row.excepted ? qsTrId("settings.runningGroup.editException") : qsTrId("settings.runningGroup.addException")
                focused: group.focusAt === row.index
                onClicked: group.exceptionWanted(row.modelData)
            }
        }
    }
}
