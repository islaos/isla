pragma ComponentBehavior: Bound

// The Settings app's Games: the games running now, one frame rate limit for every Steam game, the exceptions with their own limit, and MangoHud's in-game overlay.
import QtQuick
import qs.control
import qs.control.parts
import qs.control.states
import qs.services.games
import "games.js" as Rules

// packages/isla-system/PROTOCOL.md, "Games": every change goes to
// isla-system (Games.set), which keeps games.json and writes MangoHud's
// files; Steam starts every game with MangoHud, which reloads them live.
// The running games are scanned only while this page is on screen.
// Keyboard stops: each running game's button, the limit (Left and Right,
// Enter types a Custom rate), the pacing, the device profile and its link,
// each exception's limit, Remove and device profile, Add game, the picker's search and rows, then the overlay's
// switch, preset and position.
ControlPage {
    id: page

    readonly property var settings: Games.settings
    readonly property var exceptions: settings.exceptions
    property bool holding: false

    sections: [view.keys.group("running", Games.running.length, 1, i => page.exceptionFor(Games.running[i])), view.keys.group("limit", 2, 1, i => i === 0 && limit.edit(), (i, dir) => limit.adjust(i, dir)), view.keys.group("devices", devices.stops, 1, i => devices.press(i)), view.keys.group("exceptions", exceptionsGroup.stops, 1, i => exceptionsGroup.pressCard(i), (i, dir) => exceptionsGroup.adjustCard(i, dir)), view.keys.group("add", 1, 1, () => exceptionsGroup.pressAdd()), view.keys.group("picker", exceptionsGroup.pickerStops, 1, i => exceptionsGroup.pressPicker(i)), view.keys.group("overlay", 3, 1, i => overlay.press(i), (i, dir) => overlay.adjust(i, dir))]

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
        view.keys.index = exceptionsGroup.start(i);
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
            text: !Games.available ? qsTrId("settings.gamesPage.islasSystemHelperIsNot") : Rules.errorLine(Games.errorCode, Games.errorMessage)
        }
    }

    RunningGroup {
        shown: page.shown
        delay: 80
        settings: page.settings
        focusAt: page.view.keys.indexIn("running")
        onExceptionWanted: game => page.exceptionFor(game)
    }

    LimitGroup {
        id: limit

        shown: page.shown
        delay: 120
        settings: page.settings
        focusAt: page.view.keys.indexIn("limit")
        onLeave: page.view.keys.forceActiveFocus()
    }

    DevicesGroup {
        id: devices

        shown: page.shown
        delay: 140
        focusAt: page.view.keys.indexIn("devices")
        onProfilesWanted: page.view.openSettings("profiles")
    }

    ExceptionsGroup {
        id: exceptionsGroup

        shown: page.shown
        delay: 160
        settings: page.settings
        exceptionAt: page.view.keys.indexIn("exceptions")
        addAt: page.view.keys.indexIn("add")
        pickerAt: page.view.keys.indexIn("picker")
        onLeave: page.view.keys.forceActiveFocus()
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
