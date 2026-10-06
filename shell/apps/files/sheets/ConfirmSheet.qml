// Sheet that asks before an action that cannot be undone, then runs it on confirm.
import QtQuick
import qs.apps.files.widgets
import qs.services.state

// Asks before something that cannot be undone (delete forever, empty the
// trash): ask(title, body, label, action) runs `action` on confirm.
Sheet {
    id: sheet

    property string title
    property string body
    property string label: "Delete"
    property var action: null

    function ask(newTitle, newBody, newLabel, newAction) {
        title = newTitle;
        body = newBody;
        label = newLabel;
        action = newAction;
        open = true;
    }

    function confirm() {
        const run = action;
        open = false;
        action = null;
        if (run)
            run();
    }

    cardWidth: 400
    onDismissed: open = false
    onAccepted: confirm()

    Text {
        width: parent.width
        text: sheet.title
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(16)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        text: sheet.body
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Item {
        width: parent.width
        height: 42

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                text: "Cancel"
                onClicked: sheet.open = false
            }
            DeskButton {
                text: sheet.label
                primary: true
                danger: true
                color: hovered ? Qt.lighter(Theme.danger, 1.08) : Theme.danger
                onClicked: sheet.confirm()
            }
        }
    }
}
