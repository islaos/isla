pragma ComponentBehavior: Bound
// The form's scrolling column: the body, with the pane's edge fade.
import QtQuick
import qs.apps.calendar.compose.form
import qs.ui.scroll

Flickable {
    id: flick

    required property var form
    // The y the column stops at (the foot's top).
    required property real limit
    readonly property FormBody body: body

    x: 8
    width: parent.width - 16
    height: limit - y
    contentHeight: body.implicitHeight + 10
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    FormBody {
        id: body

        x: 6
        y: 2
        // 6 px left padding; the right keeps the scroll rail thumb clear.
        width: flick.width - 18
        form: flick.form
    }

    EdgeScroll {}
}
