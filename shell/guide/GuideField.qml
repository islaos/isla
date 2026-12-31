pragma ComponentBehavior: Bound

// The Features map's search field, which holds the keyboard while the map is up: typing searches, the arrows walk the rows a search leaves lit, Enter opens the selected one, Esc clears the words and then closes.
import QtQuick
import qs.services.guide
import qs.services.state
import qs.switcher
import qs.ui
import "map.js" as Map

// 340 x 40, radius 20, `input`, the 18 px search glyph dim at 14, 13 px
// words, a faint placeholder; Esc as a keycap while there are words.
Rectangle {
    id: field

    property bool up: false
    // Every row's place (Map.places), for the arrows.
    property var places: ({})

    function step(dx, dy) {
        Guide.select(Map.walk(places, Guide.selected, dx, dy, Guide.matched), true);
    }

    function press(event) {
        const k = event.key;
        if (k === Qt.Key_Escape) {
            if (input.text !== "")
                input.text = "";
            else
                Guide.close();
        } else if (k === Qt.Key_Down || k === Qt.Key_Up)
            step(0, k === Qt.Key_Down ? 1 : -1);
        else if (k === Qt.Key_Right || k === Qt.Key_Left || k === Qt.Key_Tab || k === Qt.Key_Backtab)
            step(k === Qt.Key_Right || k === Qt.Key_Tab ? 1 : -1, 0);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            Guide.run(Guide.selected);
        else
            return;
        event.accepted = true;
    }

    onUpChanged: {
        if (!up)
            return;
        input.text = Guide.query;
        input.forceActiveFocus();
    }

    // `isla-guide open WORDS` while the map is up: the field shows them.
    // Typing sets the query from the field, which then matches already.
    Connections {
        target: Guide
        enabled: field.up

        function onQueryChanged() {
            if (input.text.trim() !== Guide.query)
                input.text = Guide.query;
        }
    }

    width: 340
    height: 40
    radius: 20
    color: Theme.input

    Glyph {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 18
        color: Theme.inkDim
        text: Theme.glyph.search
    }

    TextInput {
        id: input

        x: 44
        width: (esc.visible ? esc.x - 8 : parent.width - 16) - x
        height: 24
        anchors.verticalCenter: parent.verticalCenter
        verticalAlignment: TextInput.AlignVCenter
        maximumLength: 80
        focus: true
        onTextChanged: Guide.setQuery(text.trim())
        inputMethodHints: Qt.ImhNoPredictiveText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accentTint2
        selectedTextColor: Theme.ink
        clip: true
        cursorDelegate: Rectangle {
            width: 2
            radius: 1
            color: Theme.accent
            visible: input.activeFocus
        }
        Keys.onPressed: event => field.press(event)

        Accessible.role: Accessible.EditableText
        Accessible.name: qsTrId("guide.guideField.searchFeatures")

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: qsTrId("guide.guideField.typeToSearch")
            font: input.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Keycap {
        id: esc

        x: parent.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        key: "Esc" // i18n: not text
    }
}
