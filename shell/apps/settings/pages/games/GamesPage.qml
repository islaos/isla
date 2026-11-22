pragma ComponentBehavior: Bound

// The Settings app's Games: the games running now, one frame rate limit for every Steam game, the exceptions with their own limit, and MangoHud's in-game overlay.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.display
import qs.control.parts
import qs.control.states
import qs.services.games
import qs.services.state
import qs.settings
import "games.js" as Rules

// packages/isla-system/PROTOCOL.md, "Games": every change goes to
// isla-system (Games.set), which keeps games.json and writes MangoHud's
// files; Steam starts every game with MangoHud, which reloads them live.
// The running games are scanned only while this page is on screen.
// Keyboard stops: each running game's button, the limit (Left and Right,
// Enter types a Custom rate), the pacing, each exception's limit and
// Remove, Add game, the picker's search and rows, then the overlay's
// switch, preset and position.
ControlPage {
    id: page

    readonly property var settings: Games.settings
    readonly property var exceptions: settings.exceptions
    property bool adding: false
    property bool holding: false

    sections: [
        view.keys.group("running", Games.running.length, 1, i => page.exceptionFor(Games.running[i])),
        view.keys.group("limit", 2, 1, i => i === 0 && limit.edit(), (i, dir) => {
            if (i === 0)
                limit.step(dir);
            else
                pacing.move(dir);
            return true;
        }),
        view.keys.group("exceptions", exceptions.length * 2, 2, i => page.card(i)?.press(i % 2), (i, dir) => page.card(i)?.adjust(i % 2, dir) ?? false),
        view.keys.group("add", 1, 1, () => add.press()),
        view.keys.group("picker", adding ? picker.stops : 0, 1, i => picker.press(i)),
        view.keys.group("overlay", 3, 1, i => overlay.press(i), (i, dir) => overlay.adjust(i, dir))
    ]

    function watch(on) {
        if (on === holding)
            return;
        holding = on;
        if (on) {
            Games.hold();
            Games.load();
        } else {
            Games.release();
        }
    }

    function card(i) {
        return cards.itemAt(Math.floor(i / 2)) as ExceptionCard;
    }

    function focusIn(index) {
        const at = view.keys.indexIn("exceptions");
        return at >= 0 && Math.floor(at / 2) === index ? at % 2 : -1;
    }

    // Shows a running game's exception (its limit lit), adding it first.
    function exceptionFor(game) {
        let i = Rules.exceptionAt(settings, game.exe, game.wine);
        if (i < 0) {
            Games.set(Rules.withException(settings, game, game));
            i = Rules.exceptionAt(Games.settings, game.exe, game.wine);
        }
        if (i < 0)
            return;
        view.keys.forceActiveFocus();
        view.keys.on = true;
        view.keys.sectionName = "exceptions";
        view.keys.index = i * 2;
    }

    function toggleAdding() {
        adding = !adding;
        if (adding)
            picker.open();
        else
            view.keys.forceActiveFocus();
    }

    onShownChanged: watch(shown)
    Component.onDestruction: watch(false)

    Group {
        shown: page.shown && (Games.errorCode !== "" || !Games.available)
        visible: shown
        delay: 40

        ErrorLine {
            x: 12
            width: parent.width - 24
            topPadding: 12
            bottomPadding: 12
            text: !Games.available ? "Isla's system helper is not running, so Games can't be changed." : Rules.errorLine(Games.errorCode, Games.errorMessage)
        }
    }

    RunningGroup {
        shown: page.shown
        delay: 80
        settings: page.settings
        focusAt: page.view.keys.indexIn("running")
        onExceptionWanted: game => page.exceptionFor(game)
    }

    Group {
        shown: page.shown
        delay: 120

        InfoRow {
            glyph: Theme.glyph.gamepad
            title: "Frame rate limit"
            sub: "Every game launched from Steam, unless it has an exception"
        }

        LimitChoice {
            id: limit

            x: 48
            width: parent.width - 60
            bottomPadding: 12
            none: "Off"
            value: page.settings.limit
            focused: page.view.keys.indexIn("limit") === 0
            onPicked: l => Games.set(Rules.withLimit(page.settings, l))
            onLeave: page.view.keys.forceActiveFocus()
        }

        InfoRow {
            indent: true
            title: "Frame pacing"
            sub: page.settings.method === "early" ? "Steadier frame times, a little more input delay" : "Less input delay, frame times vary a little more"

            Segmented {
                id: pacing

                label: "Frame pacing"
                options: [["early", "Smooth"], ["late", "Low latency"]]
                current: page.settings.method
                available: page.settings.limit > 0 || page.exceptions.some(e => e.limit > 0)
                focused: page.view.keys.indexIn("limit") === 1
                onPicked: value => Games.set(Rules.withMethod(page.settings, value))
            }
        }
    }

    Group {
        shown: page.shown
        delay: 160

        Caption {
            text: "Exceptions"
        }

        Hint {
            text: page.exceptions.length === 0 ? "A game here keeps its own limit instead of the one above. Add it from your Steam library." : ""
        }

        Repeater {
            id: cards

            model: page.exceptions

            delegate: ExceptionCard {
                focusAt: page.focusIn(index)
                onLimitPicked: l => Games.set(Rules.withExceptionLimit(page.settings, index, l))
                onRemoved: Games.set(Rules.withoutException(page.settings, index))
                onLeave: page.view.keys.forceActiveFocus()
            }
        }

        Item {
            width: parent.width
            height: add.height + 8

            PillButton {
                id: add

                x: 4
                y: 4
                width: parent.width - 8
                small: true
                text: page.adding ? "Close Add game" : "Add game"
                available: page.adding || Rules.canAdd(page.settings)
                focused: page.view.keys.indexIn("add") === 0
                onClicked: page.toggleAdding()
            }
        }

        AddGame {
            id: picker

            visible: page.adding
            settings: page.settings
            focusAt: page.view.keys.indexIn("picker")
            onAdded: (game, program) => {
                Games.set(Rules.withException(page.settings, game, program));
                page.toggleAdding();
            }
            onLeave: page.view.keys.forceActiveFocus()
        }
    }

    OverlayGroup {
        id: overlay

        shown: page.shown
        delay: 200
        settings: page.settings
        focusAt: page.view.keys.indexIn("overlay")
        onChanged: next => Games.set(next)
    }
}
