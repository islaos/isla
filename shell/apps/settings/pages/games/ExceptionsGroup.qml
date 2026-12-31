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

    // Each card's stops, which grow while its profile list is open.
    readonly property var counts: exceptions.map((e, i) => (cards.count > i ? (cards.itemAt(i) as ExceptionCard)?.stops : 0) || 2)
    readonly property int stops: counts.reduce((sum, n) => sum + n, 0)

    function start(index) {
        return counts.slice(0, index).reduce((sum, n) => sum + n, 0);
    }

    // The card holding stop `i` and the stop inside it.
    function at(i) {
        let index = 0;
        while (index < counts.length - 1 && i >= start(index + 1))
            index++;
        return [cards.itemAt(index) as ExceptionCard, i - start(index)];
    }

    function focusIn(index) {
        const k = exceptionAt - start(index);
        return exceptionAt >= 0 && k >= 0 && k < counts[index] ? k : -1;
    }

    function pressCard(i) {
        const [card, k] = at(i);
        card?.press(k);
    }

    function adjustCard(i, dir) {
        const [card, k] = at(i);
        return card?.adjust(k, dir) ?? false;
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
