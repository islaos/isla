// The path bar's editing pill: a TextInput where Enter goes, Tab completes and Esc gives up.
import QtQuick
import qs.apps.files.widgets
import qs.services.state

Rectangle {
    id: pill

    property alias text: field.text
    // False blurs the typed path (demo mode, outside ~/Demo).
    property bool revealed: true
    property bool editing: false

    signal accepted
    signal cancelled
    signal completeRequested
    signal blurred

    function focusEnd() {
        field.forceActiveFocus();
        field.cursorPosition = field.text.length;
    }

    radius: height / 2
    color: Theme.fill
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.7)

    TextInput {
        id: field

        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        layer.enabled: pill.editing && !pill.revealed
        layer.effect: DemoBlur {}

        onActiveFocusChanged: {
            if (!activeFocus && pill.editing)
                pill.blurred();
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                pill.cancelled();
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                pill.accepted();
            } else if (event.key === Qt.Key_Tab) {
                pill.completeRequested();
            } else {
                return;
            }
            event.accepted = true;
        }
    }
}
