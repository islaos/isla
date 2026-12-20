// A typeable time chip (30 high, 46 px input): "10:05", "9h30" or "14"; focus, Up or Down open the 15 min list, Enter or leaving commits, Esc reverts.
import QtQuick
import qs.services.state
import "../draft/draft.js" as Draft

Rectangle {
    id: field

    property var value: [9, 0]
    property string label

    signal committed(var hm)
    signal opened(Item anchor)
    signal closed
    // A real edit (keys, an input method's commit, a paste), never a set by code.
    signal edited
    // Keys the form wants first (Ctrl+Enter).
    signal keyPressed(KeyEvent event)

    function read(text) {
        const m = text.trim().match(/^(\d{1,2})(?:[:h]?(\d{2}))?h?$/);
        if (!m)
            return null;
        const hh = +m[1];
        const mm = +(m[2] || 0);
        return hh < 24 && mm < 60 ? [hh, mm] : null;
    }
    function commit() {
        const t = read(input.text);
        if (t && Draft.fmt(t) !== Draft.fmt(value))
            committed(t);
        else
            input.text = Draft.fmt(value);
    }
    // Scenes: types a time and commits it like Enter would.
    function type(text) {
        input.forceActiveFocus();
        input.text = text;
        commit();
        input.focus = false;
        closed();
    }
    // After a pick in the list: the field keeps the keyboard, the picked time selected.
    function settle() {
        input.text = Draft.fmt(value);
        input.forceActiveFocus();
        input.selectAll();
    }

    implicitWidth: input.width + 8
    implicitHeight: 30
    radius: 15
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    border.width: input.activeFocus ? 1.5 : 0
    border.color: Theme.accent
    onValueChanged: input.text = Draft.fmt(value)
    Component.onCompleted: input.text = Draft.fmt(value)

    TextInput {
        id: input

        anchors.centerIn: parent
        width: Math.max(46, input.contentWidth + 6)
        horizontalAlignment: TextInput.AlignHCenter
        maximumLength: 5
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        Accessible.name: field.label
        onTextEdited: field.edited()
        onActiveFocusChanged: {
            if (activeFocus) {
                selectAll();
                field.opened(field);
            } else {
                field.commit();
            }
        }
        Keys.onPressed: event => {
            field.keyPressed(event);
            if (event.accepted)
                return;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                field.commit();
                input.focus = false;
                field.closed();
            } else if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                input.text = Draft.fmt(field.value);
                input.focus = false;
                field.closed();
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                // The list is closed (the form takes these keys while it is open).
                event.accepted = true;
                field.opened(field);
            }
        }
    }
    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
