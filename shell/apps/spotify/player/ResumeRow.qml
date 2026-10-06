pragma ComponentBehavior: Bound

// Nothing playing: the last three contexts to pick up again, and the hint that typing searches.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state

// 540 wide at (20, 104) in place of the position row and the transport. The
// rows come from Spotify.load("resume"): { title, image, mosaic, play }.
// Without any, only the hint shows.
Item {
    id: resume

    property bool shown: false
    property var rows: []

    implicitWidth: 540
    implicitHeight: 102

    function refresh() {
        Spotify.load("resume", null, page => {
            resume.rows = page && !page.error ? page.rows.slice(0, 3) : [];
        });
    }

    onShownChanged: if (shown)
        refresh()

    Text {
        visible: resume.rows.length > 0
        height: 16
        text: "Pick up where you left off"
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Row {
        y: 24
        spacing: 8

        Repeater {
            model: resume.rows

            delegate: Rectangle {
                id: card

                required property var modelData

                width: (resume.width - 16) / 3
                height: 48
                radius: 14
                color: cardMouse.containsMouse ? Theme.fillHover : Theme.fill
                Accessible.role: Accessible.Button
                Accessible.name: "Play " + modelData.title

                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                CoverArt {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    source: card.modelData.image || ""
                    mosaic: card.modelData.mosaic || []
                    seed: card.modelData.title
                    glyph: Icons.forKind(card.modelData.kind)
                }
                Text {
                    x: 52
                    width: parent.width - x - 12
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: card.modelData.title
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                MouseArea {
                    id: cardMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Spotify.play(card.modelData.play)
                }
            }
        }
    }

    Row {
        y: resume.rows.length > 0 ? 84 : 0
        height: 18
        spacing: 6

        component Hint: Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        Hint {
            text: "Type to search"
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 3
            radius: 1.5
            color: Theme.inkFaint
        }
        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["Tab"]
        }
        Hint {
            text: "opens your library"
        }
    }
}
