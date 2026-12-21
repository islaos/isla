// The stepper rail: Isla's raised surface, the current step on the selected fill with an accent disc.
import io.calamares.ui 1.0
import io.calamares.core 1.0
import QtQuick 2.15

Rectangle {
    id: rail
    color: "#000000"
    implicitWidth: 244; clip: true

    Rectangle {
        anchors { fill: parent; margins: 12; rightMargin: 0 }
        radius: 16
        color: "#1f1f1f"

        Row {
            x: 16; y: 14; spacing: 10
            Image {
                source: Branding.imagePath(Branding.ProductLogo)
                width: 28; height: 28; sourceSize: Qt.size(56, 56)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Branding.string(Branding.ProductName)
                color: "#ffffff"; font { pixelSize: 15; bold: true }
            }
        }

        Column {
            x: 8; y: 60; width: parent.width - 16; spacing: 2
            Repeater {
                model: ViewManager
                Rectangle {
                    readonly property bool now: index === ViewManager.currentStepIndex
                    readonly property bool done: index < ViewManager.currentStepIndex
                    width: parent.width; height: 36; radius: 10
                    color: now ? "#16304c" : "transparent"
                    Rectangle {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        width: 20; height: 20; radius: 10
                        color: done ? "#49a2fe" : "#1fffffff"
                        border { width: now ? 2 : 0; color: "#49a2fe" }
                        Text {
                            anchors.centerIn: parent
                            text: done ? "✓" : (index + 1)
                            font.pixelSize: 11
                            color: done ? "#000000" : (now ? "#49a2fe" : "#9b9b9b")
                        }
                    }
                    Text {
                        x: 44; anchors.verticalCenter: parent.verticalCenter
                        text: display
                        color: now || done ? "#ffffff" : "#bfbfbf"
                        font { pixelSize: 13; bold: now }
                    }
                }
            }
        }

        Text {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
            wrapMode: Text.WordWrap
            text: qsTr("Nothing is written to your disk until you press Install.")
            color: "#bfbfbf"; font.pixelSize: 12
        }
    }
}
