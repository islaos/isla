pragma ComponentBehavior: Bound

// The Games page's Add game picker: a search over the Steam library, each game with its program, and the program choice when a game has several.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.control.states
import qs.services.games
import qs.services.state
import "games.js" as Rules

// The library loads each time the picker opens (Games.loadLibrary), so a
// game installed meanwhile shows. A game with one program adds at once;
// with several, its programs open under it (the helper lists the likely
// one first). A game already an exception says so and adds nothing.
// Keyboard stops (`focusAt`, -1 for none): the search (Enter types), then
// each row shown. At most 8 games show; typing narrows them.
Column {
    id: picker

    property var settings
    property int focusAt: -1
    property string query: ""
    property string opened: ""

    readonly property var matches: Rules.matching(Games.library.games ?? [], query)
    readonly property var rows: Rules.pickRows(matches, opened)
    readonly property int stops: 1 + rows.length

    signal added(var game, var program)
    signal leave

    function open() {
        query = "";
        opened = "";
        search.text = "";
        Games.loadLibrary();
        search.edit();
    }

    function press(i) {
        if (i === 0)
            search.edit();
        else
            pick(rows[i - 1]);
    }

    function taken(program) {
        return Rules.exceptionAt(settings, program.exe, program.wine) >= 0;
    }

    function pick(row) {
        if (row.program !== null) {
            if (!taken(row.program))
                added(row.game, row.program);
        } else if (row.game.exes.length === 1) {
            if (!taken(row.game.exes[0]))
                added(row.game, row.game.exes[0]);
        } else if (row.game.exes.length > 1) {
            opened = opened === row.game.appid ? "" : row.game.appid;
        }
    }

    function gameLine(game) {
        if (game.exes.length === 0)
            return qsTrId("settings.addGame.noProgramFoundInIts");
        if (game.exes.length === 1)
            return taken(game.exes[0]) ? qsTrId("settings.addGame.alreadyAnException") : Rules.programLine(game.exes[0].exe, game.exes[0].wine);
        return qsTrId("settings.addGame.nProgramSPickOne", game.exes.length);
    }

    width: parent ? parent.width : 0
    spacing: 4
    bottomPadding: 8

    SettingsField {
        id: search

        x: 4
        width: parent.width - 8
        glyph: Theme.glyph.search
        label: qsTrId("settings.addGame.searchYourSteamGames")
        placeholder: qsTrId("settings.addGame.searchYourSteamGames")
        focused: picker.focusAt === 0
        onTyped: text => {
            picker.query = text;
            picker.opened = "";
        }
        onSubmitted: picker.rows.length > 0 && picker.pick(picker.rows[0])
        onLeave: picker.leave()
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        visible: Games.libraryState === "loading"
        label: qsTrId("settings.addGame.readingTheSteamLibrary")
    }

    ErrorLine {
        x: 12
        width: parent.width - 24
        text: Games.libraryState === "failed" ? qsTrId("settings.addGame.theSteamLibraryCantBe") : ""
    }

    Repeater {
        model: picker.rows

        delegate: ListRow {
            required property var modelData
            required property int index
            readonly property bool program: modelData.program !== null

            compact: true
            glyph: program ? "" : Theme.glyph.gamepad
            glyphColor: Theme.inkDim
            title: program ? (modelData.program.wine ? modelData.program.exe + ".exe" : modelData.program.exe) : modelData.game.name // i18n: not text
            sub: program ? (picker.taken(modelData.program) ? qsTrId("settings.addGame.alreadyAnException") : modelData.program.wine ? qsTrId("settings.addGame.throughProton") : qsTrId("settings.addGame.native")) : picker.gameLine(modelData.game)
            trail: program ? "" : modelData.game.exes.length > 1 ? (picker.opened === modelData.game.appid ? Theme.glyph.chevronUp : Theme.glyph.chevronDown) : ""
            focused: picker.focusAt === index + 1
            onClicked: picker.pick(modelData)
        }
    }

    Hint {
        topPadding: 4
        text: Rules.libraryLine(Games.libraryState, Games.library, picker.matches, picker.query)
    }
}
