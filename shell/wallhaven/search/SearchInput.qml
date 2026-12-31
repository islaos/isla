pragma ComponentBehavior: Bound

// The Wallhaven search field's text input: the words, a faint placeholder and an accent cursor; Enter submits, Esc, Tab and the arrows hand the keys back.
import QtQuick
import qs.services.state
import qs.services.wallhaven

TextInput {
    id: input

    signal submitted
    signal leave(int dir)

    verticalAlignment: TextInput.AlignVCenter
    // Wallhaven's words, again when an IPC open brings new ones.
    text: Wallhaven.filters.query
    maximumLength: 200
    inputMethodHints: Qt.ImhNoPredictiveText
    clip: true
    color: Theme.ink
    selectedTextColor: Theme.ink
    selectionColor: Theme.accentTint2
    font.pixelSize: Theme.fs(14)
    font.family: Theme.font
    cursorDelegate: Rectangle {
        width: 2
        radius: 1
        color: Theme.accent
        visible: input.activeFocus
    }

    Accessible.role: Accessible.EditableText
    Accessible.name: qsTrId("wallhaven.searchInput.searchWallhaven")

    Keys.onEscapePressed: input.leave(0)
    Keys.onTabPressed: input.leave(1)
    Keys.onDownPressed: input.leave(1)
    Keys.onBacktabPressed: input.leave(-1)
    Keys.onUpPressed: input.leave(-1)
    Keys.onReturnPressed: input.submitted()
    Keys.onEnterPressed: input.submitted()

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === ""
        text: qsTrId("wallhaven.searchInput.searchWallpapers")
        font: input.font
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Connections {
        target: Wallhaven.filters

        function onQueryChanged() {
            input.text = Wallhaven.filters.query;
        }
    }
}
