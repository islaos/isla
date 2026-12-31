// The scan view's glass: the preview or a scanned page shown large, a hint when empty, a busy overlay.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.scan
import qs.services.state
import qs.ui

Rectangle {
    id: glassArea

    required property ScanController controller

    radius: 18
    color: Theme.fill
    clip: true

    Image {
        id: glassImage

        anchors.fill: parent
        anchors.margins: 18
        source: glassArea.controller.glass !== "" ? "file://" + glassArea.controller.glass : ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
        mipmap: true
        // The cached file of a new scan keeps its name; never show
        // a stale decode.
        cache: false
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 48
        spacing: 10
        visible: glassArea.controller.glass === "" && !glassArea.controller.busy

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            text: FileIcons.scan
            size: 54
            color: Theme.inkFaint
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: glassArea.controller.url === "" ? qsTrId("files.scanGlass.pickAScanner") : qsTrId("files.scanGlass.putThePageOnThe")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    // Busy: dims the glass with what is happening (over a scanned image, a
    // black dim and white text in both modes).
    Rectangle {
        id: busyDim

        readonly property bool overImage: glassArea.controller.glass !== ""

        anchors.fill: parent
        visible: glassArea.controller.busy
        color: Qt.alpha("#000000", overImage ? 0.55 : 0)

        Column {
            anchors.centerIn: parent
            spacing: 12

            PickSpinner {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 30
                color: busyDim.overImage ? "#ffffff" : Theme.ink
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: glassArea.controller.saving ? qsTrId("files.scanGlass.saving") : (glassArea.controller.previewing ? qsTrId("files.scanGlass.previewing") : qsTrId("files.scanGlass.scanningPage").arg(glassArea.controller.pages.length + 1))
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: busyDim.overImage ? "#ffffff" : Theme.ink
                renderType: Theme.textRendering
            }
        }
    }

    // Over the scanned image: a black chip with white text in both modes.
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 12
        visible: glassArea.controller.glass !== "" && !glassArea.controller.busy
        width: glassLabel.implicitWidth + 18
        height: 24
        radius: 12
        color: Qt.alpha("#000000", 0.6)

        Text {
            id: glassLabel

            anchors.centerIn: parent
            text: glassArea.controller.shownPage >= 0 ? qsTrId("files.scanGlass.page").arg(glassArea.controller.shownPage + 1) : qsTrId("files.scanGlass.preview")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: "#ffffff"
            renderType: Theme.textRendering
        }
    }
}
