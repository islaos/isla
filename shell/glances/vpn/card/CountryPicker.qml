pragma ComponentBehavior: Bound

// The VPN card's country picker: a search field over a list box of countries, the fastest server first; a click or Enter connects.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import qs.ui.scroll

// The field, 8 apart, then the list box: fill, radius 22, padding 6, six
// 36 px rows tall whatever the matches (the card keeps its height while
// typing), edge fades while it scrolls like the Agenda's. Typing filters
// (names starting with the query first, then a word starting with it, then
// containing it); Up and Down move the keyboard's row, Enter connects to
// it, Esc clears the query, then closes the card.
Column {
    id: picker

    property var deck: null
    readonly property var matches: rank(field.text)
    // The keyboard's row in `matches`: -1 until a query or an arrow key.
    property int cursor: -1

    onMatchesChanged: {
        cursor = field.text.trim() === "" ? -1 : 0;
        list.positionViewAtBeginning();
    }

    function rank(text) {
        const q = text.trim().toLowerCase();
        const all = [
            {
                id: "",
                name: "Fastest server"
            }
        ].concat(Vpn.countries);
        if (q === "")
            return all;
        const score = c => {
            const n = c.name.toLowerCase();
            return n.startsWith(q) ? 0 : n.split(" ").some(w => w.startsWith(q)) ? 1 : n.includes(q) ? 2 : 3;
        };
        return all.map(c => ({
                    c: c,
                    s: score(c)
                })).filter(x => x.s < 3).sort((a, b) => a.s - b.s).map(x => x.c);
    }

    // Focus to the field, and the country in use into view (laid out
    // first: a card just grown in a bubble has not built its rows yet).
    function takeKeys() {
        field.focusField();
        const i = matches.findIndex(c => c.id === Vpn.countryId && c.id !== "");
        if (i < 0 || !(Vpn.on || Vpn.busy))
            return;
        list.forceLayout();
        list.positionViewAtIndex(i, ListView.Center);
    }

    // The country in use again is left alone; any other connects.
    function pick(i) {
        const c = matches[i];
        if (!c || (c.id !== "" && c.id === Vpn.countryId && (Vpn.on || Vpn.state === "connecting")))
            return;
        Vpn.connect(c.id);
    }

    function moveCursor(step) {
        if (matches.length === 0)
            return;
        cursor = Math.max(0, Math.min(matches.length - 1, cursor + step));
        list.positionViewAtIndex(cursor, ListView.Contain);
    }

    function key(event) {
        switch (event.key) {
        case Qt.Key_Down:
            moveCursor(1);
            return true;
        case Qt.Key_Up:
            moveCursor(-1);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (cursor >= 0)
                pick(cursor);
            return true;
        case Qt.Key_Escape:
            if (field.text !== "")
                field.text = "";
            else if (deck)
                deck.pressEscape();
            return true;
        }
        return false;
    }

    width: parent ? parent.width : 0
    spacing: 8

    SearchField {
        id: field

        width: parent.width
        keyHandler: event => picker.key(event)
    }

    Rectangle {
        id: box

        readonly property color tone: Qt.tint(Theme.sheet, Theme.fill)

        width: parent.width
        height: 6 * 36 + 12
        radius: 22
        color: Theme.fill

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: picker.matches
            delegate: CountryRow {
                width: list.width
                current: index === picker.cursor
                onPicked: picker.pick(index)
            }

            EdgeScroll {}
        }

        Label {
            anchors.centerIn: parent
            size: 13
            color: Theme.inkDim
            text: "No country matches"
            visible: picker.matches.length === 0
        }

        EdgeFade {
            visible: list.contentY > list.originY + 1
            tone: box.tone
            atTop: true
        }
        EdgeFade {
            visible: list.contentY + list.height < list.originY + list.contentHeight - 1
            tone: box.tone
            atTop: false
        }
    }
}
