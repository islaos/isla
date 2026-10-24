// One row of the System card's top processes: the app's icon (or its initial), its name, and its CPU and memory in fixed right-aligned boxes.
import QtQuick
import qs.services.state
import "../format.js" as Format

// 36 tall; the icon 20 (`icon`, from ProcessGroup's cache), else the
// name's initial on the fill. Empty (no process) when the list is shorter.
Item {
    id: row

    property var process: null
    property string icon: ""
    readonly property string name: process ? process.name : ""

    implicitHeight: 36

    Rectangle {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: 6
        color: Theme.fill
        visible: row.name !== "" && row.icon === ""

        Text {
            anchors.centerIn: parent
            text: row.name.charAt(0).toUpperCase()
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Image {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        sourceSize: Qt.size(40, 40)
        source: row.icon
        visible: row.icon !== ""
        asynchronous: true
    }

    Text {
        x: 36
        width: cpu.x - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: row.name
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Value {
        id: cpu

        x: memory.x - 12 - width
        width: 56
        text: row.process ? row.process.cpu.toFixed(1) + "%" : ""
    }

    Value {
        id: memory

        x: row.width - 4 - width
        width: 72
        text: row.process ? Format.size(row.process.memory) : ""
    }

    component Value: Text {
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
