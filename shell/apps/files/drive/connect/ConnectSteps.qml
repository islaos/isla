pragma ComponentBehavior: Bound

// The three sign in steps of ConnectSheet with a spinner on the current one.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.ui

Rectangle {
    id: box

    // The sheet's phase: "waiting" or "done" (the steps show in these).
    property string phase: "name"

    height: steps.implicitHeight + 20
    radius: 12
    color: Theme.fill
    visible: box.phase === "waiting" || box.phase === "done"

    Column {
        id: steps

        x: 14
        y: 10
        width: parent.width - 28
        spacing: 4

        Repeater {
            model: [[qsTrId("files.connectSteps.browserOpened"), 1], [qsTrId("files.connectSteps.waitingForYouToAllow"), 2], [qsTrId("files.connectSteps.readHowMuchSpaceThe"), 3]]

            Item {
                id: step

                required property var modelData
                // 0 to come, 1 now, 2 done.
                readonly property int stage: box.phase === "done" || modelData[1] === 1 ? 2 : (modelData[1] === 2 ? 1 : 0)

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
