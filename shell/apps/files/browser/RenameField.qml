// Inline name editor for renames and new folders; Enter commits, Esc cancels.
import QtQuick
import qs.services.state

// Inline name editor for F2 and new folders: starts with the name, the
// part before the extension selected. Enter or leaving the field commits,
// Esc gives up.
Rectangle {
    id: field

    property string name
    property int fontSize: 14
    property int alignment: TextInput.AlignLeft

    signal commit(string name)
    signal cancel

    radius: 7
    color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.12))
    border.width: 1
    border.color: Theme.accent

    Component.onCompleted: {
        input.text = name;
        const dot = name.lastIndexOf(".");
        input.select(0, dot > 0 ? dot : name.length);
        input.forceActiveFocus();
    }

    property bool done: false

    function finish(ok) {
        if (done)
            return;
        done = true;
        if (ok && input.text.trim() !== "" && input.text !== name)
            commit(input.text.trim());
        else
            cancel();
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: field.alignment
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fs(field.fontSize)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        selectByMouse: true
        renderType: Theme.textRendering

        onActiveFocusChanged: {
            if (!activeFocus)
                field.finish(true);
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape)
                field.finish(false);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                field.finish(true);
            else
                return;
            event.accepted = true;
        }
    }
}
