// What ConnectSheet tells the user in each phase, red when it failed.
import QtQuick
import qs.services.state
import qs.ui

Text {
    id: body

    property string phase: "name"
    property string error: ""

    text: ({
            "name": qsTrId("files.connectBody.yourBrowserOpensGooglesSign"),
            "waiting": qsTrId("files.connectBody.yourBrowserOpenedGooglesSign"),
            "done": qsTrId("files.connectBody.itIsInTheSidebar"),
            "failed": body.error || qsTrId("files.connectBody.googleDidNotAnswer")
        })[body.phase]
    wrapMode: Text.Wrap
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: body.phase === "failed" ? Theme.danger : Theme.inkDim
    renderType: Theme.textRendering
}
