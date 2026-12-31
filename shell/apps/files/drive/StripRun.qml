pragma ComponentBehavior: Bound

// A running backup's numbers in its folder strip: the bar, counts, speed, time left and the files going up.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui
import "../core/drive-words.js" as Words

Column {
    id: run

    // The run's `stats` (PROTOCOL.md, "Google Drive").
    property var stats: ({})
    readonly property real fraction: stats.totalBytes > 0 ? stats.bytes / stats.totalBytes : (stats.totalFiles > 0 ? stats.files / stats.totalFiles : 0)

    function remaining(seconds) {
        if (!(seconds > 0))
            return "";
        if (seconds < 60)
            return qsTrId("files.stripRun.lessThanAMinuteLeft");
        const minutes = Math.round(seconds / 60);
        return minutes < 60 ? qsTrId("files.stripRun.nMinLeft", minutes) : Words.say(qsTrId("files.stripRun.hMinLeft"), [Math.floor(minutes / 60), minutes % 60]);
    }

    component Small: Text {
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    spacing: 8

    Rectangle {
        width: run.width
        height: 5
        radius: 2.5
        color: Theme.fill

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, run.fraction))
            height: parent.height
            radius: 2.5
            color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: 400
                }
            }
        }
    }

    Item {
        width: run.width
        height: 16

        Row {
            spacing: 14

            Small {
                text: Words.say(qsTrId("files.stripRun.of"), [Words.number(run.stats.files), Words.files(run.stats.totalFiles)])
                font.weight: Font.Bold
                color: Theme.ink
            }
            Small {
                text: Words.say(qsTrId("files.stripRun.of"), [Files.formatSize(run.stats.bytes || 0), Files.formatSize(run.stats.totalBytes || 0)])
            }
            Small {
                visible: run.stats.speed > 0
                text: Files.formatSize(run.stats.speed || 0) + "/s"
            }
        }
        Small {
            anchors.right: parent.right
            text: run.remaining(run.stats.eta)
        }
    }

    Repeater {
        model: (run.stats.transferring || []).slice(0, 4)

        Item {
            id: file

            required property var modelData
            // restic names the files it reads without their sizes: no bar.
            readonly property bool sized: modelData.size > 0

            width: run.width
            height: 20

            Glyph {
                id: mark

                anchors.verticalCenter: parent.verticalCenter
                text: FileIcons.kind(null)
                size: 13
                color: Theme.inkDim
            }
            Small {
                anchors.left: mark.right
                anchors.leftMargin: 10
                anchors.right: file.sized ? track.left : parent.right
                anchors.rightMargin: file.sized ? 16 : 0
                anchors.verticalCenter: parent.verticalCenter
                text: Files.tilde(file.modelData.name)
                elide: Text.ElideMiddle
                color: Theme.ink
            }
            Rectangle {
                id: track

                anchors.right: size.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: file.sized
                width: 140
                height: 5
                radius: 2.5
                color: Theme.fill

                Rectangle {
                    width: parent.width * (file.modelData.size > 0 ? Math.min(1, file.modelData.bytes / file.modelData.size) : 0)
                    height: parent.height
                    radius: 2.5
                    color: Theme.accent
                }
            }
            Small {
                id: size

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: file.sized
                width: 64
                horizontalAlignment: Text.AlignRight
                text: Files.formatSize(file.modelData.size || 0)
            }
        }
    }
}
