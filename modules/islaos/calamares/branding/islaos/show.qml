// The Installing page: Isla's mark and a few calm lines while the system is written.
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: show

    Rectangle { anchors.fill: parent; z: -1; color: "#000000" }

    component Card: Slide {
        property string head
        property string body
        Rectangle { anchors.fill: parent; color: "#000000" }
        Image {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 70 }
            source: "isla-mark.svg"; width: 96; height: 96; sourceSize: Qt.size(192, 192)
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 200 }
            text: head; color: "#ffffff"; font { pixelSize: 28; bold: true }
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 252 }
            width: parent.width - 120; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap; text: body; color: "#bfbfbf"; font.pixelSize: 16
        }
    }

    function onActivate() { show.currentSlide = 0 }
    function onLeave() { }

    Timer { interval: 9000; running: true; repeat: true; onTriggered: show.goToNextSlide() }

    Card { head: "Installing islaOS"; body: "Keep the computer plugged in. Do not remove the medium." }
    Card { head: "Isla is the desktop"; body: "Launcher, panel and settings are one shell, themed from a single palette." }
    Card { head: "The system is a flake"; body: "Your settings live in /etc/nixos. Rebuild it any time, or roll back." }
    Card { head: "Almost there"; body: "When it is done, restart and sign in with the account you made." }
}
