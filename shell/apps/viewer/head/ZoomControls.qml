// Isla Viewer's zoom in the head: zoom out, the readout (48 wide, 13 bold tabular), zoom in, then Fit and 100% as a segmented pair, the ones true now lit.
import QtQuick
import qs.apps.viewer.parts
import qs.services.state

// Everything reads `port` (ViewPort): `zoomPercent` changes only when its
// rounded value does, and the pair's lit rows follow two booleans, so a
// zoom's glide re-evaluates nothing else. A small picture shows at 100%
// at fit: both are lit then.
Row {
    id: zoom

    property var port: null
    property var tips: null

    readonly property bool atFit: port !== null && port.fitted
    readonly property bool atOne: port !== null && port.zoomPercent === 100

    spacing: 4

    ViewerButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.zoomOut
        quiet: true
        tipTitle: qsTrId("viewer.zoomControls.zoomOut")
        tipKey: "-"
        tips: zoom.tips
        onClicked: zoom.port?.zoomOut()
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 48
        horizontalAlignment: Text.AlignHCenter
        text: zoom.port ? zoom.port.zoomPercent + "%" : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTrId("viewer.zoomControls.zoom").arg(text)
    }
    ViewerButton {
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.zoomIn
        quiet: true
        tipTitle: qsTrId("viewer.zoomControls.zoomIn")
        tipKey: "+"
        tips: zoom.tips
        onClicked: zoom.port?.zoomIn()
    }
    Item {
        width: 4
        height: 1
    }
    MiniSegmented {
        anchors.verticalCenter: parent.verticalCenter
        options: [["fit", qsTrId("viewer.zoomControls.fit"), qsTrId("viewer.zoomControls.fit"), "0"], ["actual", "100%", "100%", "1"]]
        chosen: [zoom.atFit ? "fit" : "", zoom.atOne ? "actual" : ""]
        tips: zoom.tips
        onPicked: value => {
            if (value === "fit")
                zoom.port?.fit();
            else
                zoom.port?.actual();
        }
    }
}
