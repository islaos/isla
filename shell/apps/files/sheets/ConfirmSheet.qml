// Sheet that asks before an action that cannot be undone, then runs it on confirm.
import QtQuick
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state

// Asks before something that cannot be undone (delete forever, empty the
// trash): ask(title, body, label, action, about) runs `action` on confirm.
// `about` is the path the texts name, if any: demo mode blurs them when it
// is outside ~/Demo.
Sheet {
    id: sheet

    property string title
    property string body
    property string label: qsTrId("files.confirmSheet.delete")
    property var action: null
    property string about: ""
    readonly property bool veiled: about !== "" && !Demo.reveals(about)

    function ask(newTitle, newBody, newLabel, newAction, newAbout) {
        title = newTitle;
        body = newBody;
        label = newLabel;
        action = newAction;
        about = newAbout || "";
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
        layer.enabled: sheet.veiled
        layer.effect: DemoBlur {}
    }
    Text {
        width: parent.width
        text: sheet.body
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
        layer.enabled: sheet.veiled
        layer.effect: DemoBlur {}
    }
    Item {
        width: parent.width
        height: 42

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                text: qsTrId("files.confirmSheet.cancel")
                onClicked: sheet.open = false
            }
            DeskButton {
                text: sheet.label
                primary: true
                danger: true
                onClicked: sheet.confirm()
            }
        }
    }
}
