pragma ComponentBehavior: Bound

// Connecting a Google account: name it, continue in the browser, wait for Google, then done or failed.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.sheets
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// connect() asks for the account's name in Files, then `driveConnect`
// opens Google's sign in page; reconnect(remote) starts at the browser
// step for an account that is signed out. The steps follow the
// `driveConnect` events for that remote; Open browser again first waits
// for the core to stop the old sign in.
Sheet {
    id: sheet

    // "name", "waiting", "done" or "failed".
    property string phase: "name"
    property string remote: ""
    property string error: ""
    property bool again: false
    // From Open browser again until the new sign in has started: the old
    // one's events are not this sheet's.
    property bool restarting: false

    function connect() {
        phase = "name";
        remote = "";
        again = false;
        field.text = Files.drive.accounts.length === 0 ? "Personal" : "";
        open = true;
        field.forceActiveFocus();
        field.selectAll();
    }

    function reconnect(name) {
        again = true;
        remote = name;
        field.text = Files.drive.labelOf(name);
        open = true;
        start();
    }

    function start() {
        error = "";
        phase = "waiting";
        const started = (ok, result) => {
            sheet.restarting = false;
            if (ok && !sheet.open)
                Files.drive.cancelConnect(result);
            else if (ok)
                sheet.remote = result;
            else
                sheet.fail(String(result));
        };
        if (again)
            Files.drive.reconnect(remote, started);
        else
            Files.drive.connect(field.text.trim(), started);
    }

    function fail(text) {
        error = text;
        phase = "failed";
    }

    function restart() {
        const old = remote;
        if (!again)
            remote = "";
        error = "";
        phase = "waiting";
        restarting = true;
        if (old === "") {
            start();
            return;
        }
        Files.drive.cancelConnect(old, () => {
            if (sheet.open)
                sheet.start();
            else
                sheet.restarting = false;
        });
    }

    function close() {
        if (phase === "waiting" && remote !== "")
            Files.drive.cancelConnect(remote);
        open = false;
    }

    function accept() {
        if (phase === "name" && field.text.trim() !== "")
            start();
        else if (phase !== "waiting")
            close();
    }

    cardWidth: 460
    onDismissed: close()
    onAccepted: accept()

    Connections {
        target: Files.drive

        function onConnectEvent(message) {
            if (message.remote !== sheet.remote || sheet.phase !== "waiting" || sheet.restarting)
                return;
            if (message.state === "done" || message.state === "failed") {
                sheet.phase = message.state;
                sheet.error = message.error || "";
            } else if (message.state === "cancelled") {
                sheet.fail("The sign in was cancelled.");
            }
        }
    }

    SheetHead {
        glyph: FileIcons.google
        tint: Theme.accent
        danger: sheet.phase === "failed"
        title: ({
                "name": "Connect Google account",
                "waiting": "Continue in your browser",
                "done": field.text.trim() + " is connected",
                "failed": "Could not connect " + field.text.trim()
            })[sheet.phase]
        sub: sheet.phase === "name" ? "Google Drive in Isla Files" : (sheet.again ? "Reconnecting " : "Connecting ") + field.text.trim()
    }

    Text {
        width: parent.width
        text: ({
                "name": "Your browser opens Google's sign in page. The account then shows up in the sidebar as a place, and you can back up any folder from its right click menu.",
                "waiting": "Your browser opened Google's sign in page. Choose the account and allow Isla to see and add files in your Drive. Isla never sees your password.",
                "done": "It is in the sidebar under Google Drive. Back up a folder from its right click menu.",
                "failed": sheet.error || "Google did not answer."
            })[sheet.phase]
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: sheet.phase === "failed" ? Theme.danger : Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        width: parent.width
        height: steps.implicitHeight + 20
        radius: 12
        color: Theme.fill
        visible: sheet.phase === "waiting" || sheet.phase === "done"

        Column {
            id: steps

            x: 14
            y: 10
            width: parent.width - 28
            spacing: 4

            Repeater {
                model: [["Browser opened", 1], ["Waiting for you to allow access", 2], ["Read how much space the account has", 3]]

                Item {
                    id: step

                    required property var modelData
                    // 0 to come, 1 now, 2 done.
                    readonly property int stage: sheet.phase === "done" || modelData[1] === 1 ? 2 : (modelData[1] === 2 ? 1 : 0)

                    width: steps.width
                    height: 24

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        visible: step.stage !== 1
                        text: step.stage === 2 ? FileIcons.check : FileIcons.gdrive
                        size: 15
                        color: step.stage === 2 ? Theme.success : Theme.inkFaint
                    }
                    PickSpinner {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 1
                        size: 14
                        color: Theme.accent
                        visible: step.stage === 1
                    }
                    Text {
                        x: 26
                        anchors.verticalCenter: parent.verticalCenter
                        text: step.modelData[0]
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        font.weight: step.stage === 1 ? Font.Bold : Font.Normal
                        color: step.stage === 0 ? Theme.inkFaint : Theme.ink
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }

    Text {
        visible: !sheet.again
        text: "Name in Files"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        width: parent.width
        height: 40
        radius: 12
        visible: !sheet.again
        color: Theme.input
        border.width: field.activeFocus ? 1 : 0
        border.color: Theme.accent

        Avatar {
            id: avatar

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            label: field.text
            remote: sheet.remote
        }
        TextInput {
            id: field

            anchors.left: avatar.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            readOnly: sheet.phase !== "name"
            maximumLength: 40
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            selectByMouse: true
            renderType: Theme.textRendering
        }
    }

    Item {
        width: parent.width
        height: 42

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                visible: sheet.phase === "waiting" || sheet.phase === "failed"
                available: !sheet.restarting
                text: sheet.phase === "failed" ? "Try again" : "Open browser again"
                glyph: FileIcons.web
                onClicked: sheet.restart()
            }
            DeskButton {
                text: sheet.phase === "done" ? "Done" : (sheet.phase === "failed" ? "Close" : "Cancel")
                primary: sheet.phase === "done"
                onClicked: sheet.close()
            }
            DeskButton {
                visible: sheet.phase === "name"
                available: field.text.trim() !== ""
                text: "Continue in your browser"
                primary: true
                onClicked: sheet.start()
            }
        }
    }
}
