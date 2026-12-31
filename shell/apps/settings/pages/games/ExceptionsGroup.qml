pragma ComponentBehavior: Bound

// The Games page's Exceptions: each game with its own limit, the Add game button and the picker under it.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.games
import "games.js" as Rules

// Keyboard stops (`exceptionAt`, `addAt` and `pickerAt` are the page's
// indexes in each section, -1 for none): each exception's limit and Remove,
// the Add game button, then the picker's search and rows. `leave` hands
// the keys back to the page.
Group {
    id: group

    property var settings
    property int exceptionAt: -1
    property int addAt: -1
    property int pickerAt: -1
    property bool adding: false

    readonly property var exceptions: settings.exceptions
    readonly property int pickerStops: adding ? picker.stops : 0

    signal leave

    function card(i) {
        return cards.itemAt(Math.floor(i / 2)) as ExceptionCard;
    }

    function focusIn(index) {
        return exceptionAt >= 0 && Math.floor(exceptionAt / 2) === index ? exceptionAt % 2 : -1;
    }

    function pressCard(i) {
        card(i)?.press(i % 2);
    }

    function adjustCard(i, dir) {
        return card(i)?.adjust(i % 2, dir) ?? false;
    }

    function pressPicker(i) {
        picker.press(i);
    }

    function pressAdd() {
        add.press();
    }

    function toggleAdding() {
        adding = !adding;
        if (adding)
            picker.open();
        else
            leave();
    }

    Caption {
        text: qsTrId("settings.exceptionsGroup.exceptions")
    }

    Hint {
        text: group.exceptions.length === 0 ? qsTrId("settings.exceptionsGroup.aGameHereKeepsIts") : ""
    }

    Repeater {
        id: cards

        model: group.exceptions

        delegate: ExceptionCard {
            focusAt: group.focusIn(index)
            onLimitPicked: l => Games.set(Rules.withExceptionLimit(group.settings, index, l))
            onRemoved: Games.set(Rules.withoutException(group.settings, index))
            onLeave: group.leave()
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
            text: group.adding ? qsTrId("settings.exceptionsGroup.closeAddGame") : qsTrId("settings.exceptionsGroup.addGame")
            available: group.adding || Rules.canAdd(group.settings)
            focused: group.addAt === 0
            onClicked: group.toggleAdding()
        }
    }

    AddGame {
        id: picker

        visible: group.adding
        settings: group.settings
        focusAt: group.pickerAt
        onAdded: (game, program) => {
            Games.set(Rules.withException(group.settings, game, program));
            group.toggleAdding();
        }
        onLeave: group.leave()
    }
}
