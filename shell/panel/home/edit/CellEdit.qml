// A widget in edit mode: the drag surface, the selection ring, the remove badge and the resize grip.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: controls

    required property var cell
    readonly property var edit: cell.grid.edit
    readonly property bool selected: edit.selected === cell.wid

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
        visible: controls.selected
    }

    MouseArea {
        id: surface

        property point start

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        preventStealing: true
        hoverEnabled: true
        cursorShape: controls.edit.drag.moving ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: mouse => {
            start = controls.cell.grid.drags.local(surface, mouse);
            controls.edit.selected = controls.cell.wid;
        }
        onPositionChanged: mouse => pressed && controls.cell.grid.drags.dragTo(controls.cell, start, surface.mapToItem(null, mouse.x, mouse.y))
        onReleased: controls.cell.grid.drags.release()
        onCanceled: controls.edit.drag.cancel()
    }

    CellKnob {
        x: -7
        y: -7
        fill: Theme.overlay
        glyph: String.fromCodePoint(0xF0374)
        label: qsTrId("panel.cellEdit.remove").arg(controls.cell.def.label)
        onClicked: controls.edit.remove(controls.cell.wid)
    }

    CellKnob {
        x: parent.width - 17
        y: parent.height - 17
        visible: controls.selected
        fill: Theme.accent
        ink: Theme.inkOnAccent
        glyph: String.fromCodePoint(0xF0043)
        cursor: Qt.SizeFDiagCursor
        onDragged: at => controls.cell.grid.drags.stretch(controls.cell.wid, at)
        onReleased: controls.edit.drag.drop()
    }
}
