// The mouse's side buttons walk the history anywhere over the view. Nothing under them takes these buttons; open sheets and menus catch all buttons first, and Quick Look keeps them to itself.
import QtQuick

TapHandler {
    id: buttons

    required property var desk

    acceptedButtons: Qt.BackButton | Qt.ForwardButton
    onTapped: (eventPoint, button) => {
        if (button === Qt.BackButton)
            buttons.desk.history.goBack();
        else
            buttons.desk.history.goForward();
    }
}
