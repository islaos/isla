// A right click on an event: asks the view for its menu at the pointer.
import QtQuick

MouseArea {
    id: area

    required property var view
    required property var event

    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    onPressed: mouse => {
        area.view.menuEvent = area.event;
        area.view.menuRequested(area.event, area, mouse.x, mouse.y);
    }
}
