// One browser row: a section header, or an item with art, two lines and a trailing detail.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.player
import qs.services.state
import qs.ui

// One row of the browser: a section header, or an item with its art, two
// lines of text and a trailing detail. The selected row trades the detail
// for what Enter will do, like the launcher's rows.
Item {
    id: row

    required property var modelData
    required property int index
    property bool current: false
    property bool playing: false

    readonly property bool isHeader: modelData.kind === "header"
    readonly property string action: !modelData.play ? ""
        : modelData.play.skip !== undefined ? "Skip to"
        : modelData.play.device !== undefined ? "Play here"
        : "Play"

    signal picked(int index)
    signal opened(int index)
    signal hovered(int index)

    height: isHeader ? 30 : 46

    Text {
        x: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        visible: row.isHeader
        text: row.modelData.title
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
        color: Theme.inkFaint
        renderType: Text.NativeRendering
    }

    Item {
        anchors.fill: parent
        visible: !row.isHeader

        CoverArt {
            id: art

            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            visible: row.modelData.kind !== "device"
            round: row.modelData.kind === "artist"
            source: row.modelData.image || ""
            seed: row.modelData.title || ""
            glyph: Icons.forKind(row.modelData.kind)
        }

        // Devices get their glyph instead of art.
        Rectangle {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            radius: 17
            visible: row.modelData.kind === "device"
            color: row.modelData.active ? Theme.accent : Theme.fill

            Glyph {
                anchors.centerIn: parent
                size: 17
                color: row.modelData.active ? Theme.onAccent : Theme.ink
                text: Icons.forDevice(row.modelData.deviceType || "")
            }
        }

        Column {
            x: art.x + art.width + 12
            width: trailing.x - x - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.modelData.title || ""
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                color: row.playing ? Theme.accent : Theme.ink
                renderType: Text.NativeRendering
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.modelData.subtitle || ""
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }

        Item {
            id: trailing

            x: parent.width - width - 10
            width: Math.max(detail.implicitWidth, hint.implicitWidth) + (chevron.visible ? chevron.width + 4 : 0)
            height: parent.height

            Text {
                id: detail

                anchors.right: chevron.visible ? chevron.left : parent.right
                anchors.rightMargin: chevron.visible ? 4 : 0
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.meta || ""
                font.family: Theme.font
                font.pixelSize: 12
                font.features: { "tnum": 1 }
                color: Theme.inkFaint
                opacity: row.current && row.action !== "" ? 0 : 1
                renderType: Text.NativeRendering

                Behavior on opacity {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Row {
                id: hint

                anchors.right: chevron.visible ? chevron.left : parent.right
                anchors.rightMargin: chevron.visible ? 4 : 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                opacity: row.current && row.action !== "" ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.action
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    color: Theme.inkDim
                    text: Theme.glyph.enter
                }
            }

            // Albums, artists and readable playlists open into their tracks.
            Item {
                id: chevron

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                visible: row.modelData.open !== null && row.modelData.open !== undefined

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: Theme.fillHover
                    opacity: chevronMouse.containsMouse ? 1 : 0
                }
                Glyph {
                    anchors.centerIn: parent
                    size: 16
                    color: row.current ? Theme.ink : Theme.inkFaint
                    text: Icons.open
                }
                MouseArea {
                    id: chevronMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.opened(row.index)
                    Accessible.role: Accessible.Button
                    Accessible.name: "Open " + (row.modelData.title || "")
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: 40
        enabled: !row.isHeader
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Only real pointer motion selects, so a list scrolling under a
        // resting cursor doesn't steal the selection.
        onPositionChanged: row.hovered(row.index)
        onClicked: row.modelData.play ? row.picked(row.index) : row.opened(row.index)
    }
}
