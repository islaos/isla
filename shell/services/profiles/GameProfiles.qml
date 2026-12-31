pragma Singleton

// The automatic profile per game (game-profiles.json): the default and each exception's choice; GameSession acts on them.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.games
import "game-rules.js" as Rules

Singleton {
    id: root

    readonly property var state: store.data
    readonly property bool settled: store.settled
    readonly property var ids: Profiles.list.map(p => p.id)
    readonly property string fallback: ids.includes(state.fallback) ? state.fallback : ""
    // The profile a running game has on, null for none.
    readonly property var active: Games.running.length > 0 ? Profiles.find(state.on) : null

    function start() {
    }

    function save(changes) {
        store.save(changes);
    }

    function choiceOf(exception) {
        return Rules.choice(state.games, Rules.key(exception), ids);
    }

    function profileFor(game) {
        return Profiles.find(Rules.profileFor(state, Rules.key(game), Games.settings.exceptions, ids));
    }

    function setDefault(id) {
        save({
            fallback: id
        });
        session.evaluate();
    }

    // `id` null: same as every game.
    function setFor(exception, id) {
        const games = Object.assign({}, state.games);
        games[Rules.key(exception)] = id ?? undefined;
        save({
            games: games
        });
        session.evaluate();
    }

    readonly property GameSession session: GameSession {
        rules: root
    }

    onIdsChanged: Qt.callLater(session.evaluate)

    Connections {
        target: Games

        function onRunningChanged() {
            root.session.evaluate();
        }

        function onSettingsChanged() {
            root.session.evaluate();
        }
    }

    // Also while the Games page holds the watch: its first answer counts.
    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "gamesRunning" && Games.watching)
                Qt.callLater(() => {
                    root.session.heard = true;
                });
        }
    }

    StateFile {
        id: store

        name: "game-profiles.json" // i18n: not text
        empty: ({
                fallback: "",
                games: {},
                snapshot: null,
                pending: {},
                order: [],
                on: ""
            })
    }
}
