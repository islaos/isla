// The one highlight of the result pane, springing between rows: accent tint for the keyboard, a neutral fill under the pointer.
import QtQuick
import qs.ui
import qs.ui.motion
import qs.apps.spotify.browse.results
import "../../selection.js" as Selection
import qs.services.state

Rectangle {
    id: shade

    required property ResultList pane
    // A queue row is being dragged: its own lift stands in for the highlight.
    required property bool lifted
    readonly property int selected: pane.selected

    y: spring.value
    width: parent.width
    height: selected >= 0 && selected < pane.rows.length ? Selection.heightOf(pane.rows[selected]) : 48
    radius: 12
    color: pane.byKeyboard ? Theme.selected : Theme.hover
    opacity: selected >= 0 && !lifted ? 1 : 0
    onSelectedChanged: {
        if (selected < 0)
            return;
        spring.target = pane.tops[selected];
        if (opacity < 0.05)
            spring.snap();
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    Spring {
        id: spring

        response: 0.3
        dampingFraction: 0.82
        epsilon: 0.1
    }
}
