// The Graphics page, for a card NVIDIA's own driver supports: that driver or Mesa, one card each. The choice is the text the summary shows and the islaos job reads.
import io.calamares.core 1.0
import io.calamares.ui 1.0
import QtQuick 2.15

Rectangle {
    id: page
    anchors.fill: parent
    color: "{{sheet}}"

    component Option: Rectangle {
        id: option
        required property string choice
        required property string body
        readonly property bool on: config.packageChoice === choice
        width: parent.width
        height: words.height + 36
        radius: 20
        color: on ? "{{selected}}" : (area.containsMouse ? "{{hoverFill}}" : "{{raised}}")
        border {
            width: activeFocus ? 2 : 0
            color: "{{accent}}"
        }
        activeFocusOnTab: true
        Accessible.role: Accessible.RadioButton
        Accessible.name: choice
        Accessible.description: body
        Accessible.checkable: true
        Accessible.checked: on
        Accessible.onPressAction: pick()
        Keys.onSpacePressed: pick()
        function pick() {
            config.packageChoice = choice;
        }

        Rectangle {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 11
            color: option.on ? "{{accent}}" : "transparent"
            border {
                width: option.on ? 0 : 2
                color: "{{disabled}}"
            }
            Rectangle {
                visible: option.on
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: "{{inkOnAccent}}"
            }
        }
        Column {
            id: words
            x: 58
            width: parent.width - x - 20
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text: option.choice
                color: "{{ink}}"
                font {
                    pixelSize: 15
                    bold: true
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                lineHeight: 1.2
                text: option.body
                color: "{{inkDim}}"
                font.pixelSize: 14
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: option.pick()
        }
    }

    Column {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 24
        }
        spacing: 12
        Text {
            text: qsTr("Graphics driver")
            color: "{{ink}}"
            font {
                pixelSize: 24
                bold: true
            }
        }
        Text {
            width: parent.width
            bottomPadding: 8
            wrapMode: Text.WordWrap
            text: qsTr("This computer has an NVIDIA card. Pick what runs it on the installed system.")
            color: "{{inkDim}}"
            font.pixelSize: 14
        }
        Option {
            choice: "NVIDIA driver"
            body: qsTr("Best for games, video and CUDA. It is not open source, and the install downloads it from NVIDIA.")
        }
        Option {
            choice: "Mesa (open source)"
            body: qsTr("What is running now. Games are slower and there is no CUDA.")
        }
        Text {
            width: parent.width
            topPadding: 4
            wrapMode: Text.WordWrap
            text: qsTr("You can change this later in /etc/nixos/local.nix.")
            color: "{{inkDim}}"
            font.pixelSize: 13
        }
    }
}
