// The Installing page: Isla's mark and a few calm lines while the system is written.
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: show

    Rectangle {
        anchors.fill: parent
        z: -1
        color: "{{sheet}}"
    }

    component Card: Slide {
        property string head
        property string body
        Column {
            anchors.centerIn: parent
            width: parent.width - 120
            spacing: 14
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "isla-mark.svg"
                width: 72
                height: 72
                sourceSize: Qt.size(144, 144)
            }
            Item {
                width: 1
                height: 10
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: head
                color: "{{ink}}"
                font {
                    pixelSize: 26
                    bold: true
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: body
                color: "{{inkDim}}"
                font.pixelSize: 15
                lineHeight: 1.25
            }
        }
    }

    function onActivate() {
        show.currentSlide = 0;
    }
    function onLeave() {
    }

    Timer {
        interval: 9000
        running: true
        repeat: true
        onTriggered: show.goToNextSlide()
    }

    Card {
        head: "Installing islaOS"
        body: "Keep the computer plugged in. Do not remove the medium."
    }
    Card {
        head: "Isla is the desktop"
        body: "Launcher, panel and settings are one shell, themed from a single palette."
    }
    Card {
        head: "The system is a flake"
        body: "Your settings live in /etc/nixos. Rebuild it any time, or roll back."
    }
    Card {
        head: "Almost there"
        body: "When it is done, restart and sign in with the account you made."
    }
}
