pragma ComponentBehavior: Bound

// The strip over a backed up folder (running, done, failed, waiting) or over a Drive folder a backup fills.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../core/drive-words.js" as Words

// On a local folder with a backup it says what the backup is doing; done
// shows for 10 s after a run ends, then the strip goes. On a Drive folder
// that is a backup's destination it names the folder that feeds it.
// Height 0 when there is nothing to say.
Item {
    id: strip

    property string folderPath: ""
    // The Desk (FilesView): navigation and its overlays.
    property var desk: null
    readonly property bool onDrive: folderPath.startsWith("drive:")
    readonly property var backup: onDrive ? Files.drive.backupForDest(folderPath) : (folderPath.startsWith("/") ? Files.drive.backupFor(folderPath) : null)
    readonly property var status: backup ? backup.status || {} : ({})
    readonly property string label: backup ? Files.drive.labelOf(backup.remote) : ""
    readonly property real finished: status.finished || 0
    // The last `finished` whose done strip has had its 10 s.
    property real collapsedAt: 0
    readonly property var look: {
        if (!backup)
            return null;
        if (onDrive)
            return Words.source(backup, Files.tilde(backup.source));
        if (status.state === "done" && finished <= collapsedAt)
            return null;
        return Words.strip(backup, label, Files.formatSize);
    }
    readonly property color tone: look ? ({
            "run": Theme.accent,
            "ok": Theme.success,
            "bad": Theme.danger,
            "wait": Theme.warning
        })[look.tone] : Theme.ink

    function settle() {
        const left = (finished + 10) * 1000 - Date.now();
        if (left > 0) {
            collapse.interval = left;
            collapse.restart();
        } else {
            collapsedAt = finished;
        }
    }

    function backUpNow() {
        desk.overlays.drive.backUpNow(backup);
    }

    implicitHeight: look ? card.height + 8 : 0
    visible: look !== null
    onFinishedChanged: settle()
    Component.onCompleted: settle()

    Timer {
        id: collapse

        onTriggered: strip.collapsedAt = strip.finished
    }

    Rectangle {
        id: card

        width: parent.width
        height: head.height + (running.visible ? running.implicitHeight + 14 : 0)
        radius: 14
        color: strip.look && strip.look.tone !== "ok" ? Qt.alpha(strip.tone, 0.1) : Theme.fill
        border.width: strip.look && strip.look.tone !== "ok" ? 1 : 0
        border.color: Qt.alpha(strip.tone, 0.45)

        Item {
            id: head

            width: parent.width
            height: 50

            Glyph {
                id: mark

                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: strip.look ? FileIcons[strip.look.glyph] || "" : ""
                size: 20
                color: strip.tone
            }
            Column {
                anchors.left: mark.right
                anchors.leftMargin: 12
                anchors.right: actions.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                layer.enabled: strip.backup !== null && !Demo.reveals(strip.backup.source)
                layer.effect: DemoBlur {}

                Text {
                    width: parent.width
                    text: strip.look ? strip.look.title : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width
                    text: strip.look ? strip.look.sub : ""
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
            StripActions {
                id: actions

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                strip: strip
            }
        }

        StripRun {
            id: running

            x: 14
            anchors.top: head.bottom
            width: parent.width - 28
            visible: strip.status.state === "running" && !strip.onDrive
            stats: strip.status.stats || {}
        }
    }
}
