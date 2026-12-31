// The detail's Google Meet block: 40 px tile, "Google Meet", Join, the link with copy, and "link found in the description" when it came from text.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.services.state
import qs.ui
import "lib/detail-text.js" as Copy
import "../compose/glyphs.js" as G

Rectangle {
    id: block

    required property var view
    required property var event
    readonly property bool fromText: event.meetSource === "description" || event.meetSource === "location"

    implicitHeight: column.implicitHeight + 16
    radius: 16
    color: Theme.fill

    Column {
        id: column

        x: 10
        y: 8
        width: parent.width - 20
        spacing: 4

        Item {
            width: parent.width
            height: 48

            Rectangle {
                id: tile

                anchors.verticalCenter: parent.verticalCenter
                width: 40
                height: 40
                radius: 12
                color: Theme.successTint

                Glyph {
                    anchors.centerIn: parent
                    text: G.video
                    size: 21
                    color: Theme.success
                }
            }
            Text {
                x: tile.width + 10
                width: join.x - x - 8
                height: 28
                verticalAlignment: Text.AlignVCenter
                text: "Google Meet" // i18n: not text
                elide: Text.ElideRight
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            PillButton {
                id: join

                anchors.right: parent.right
                y: 0
                small: true
                accent: true
                glyph: G.video
                text: qsTrId("calendar.meetBlock.join")
                onClicked: CalendarStore.join(block.event.id)
            }
            Row {
                x: tile.width + 10
                y: 28
                width: parent.width - x
                height: 20
                spacing: 2

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - 24)
                    text: Copy.meetLabel(block.event.meetUrl)
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.features: {
                        "tnum": 1
                    }
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
                CircleButton {
                    anchors.verticalCenter: parent.verticalCenter
                    diameter: 22
                    dim: true
                    glyph: G.copy
                    glyphSize: 13
                    label: qsTrId("calendar.meetBlock.copyLink")
                    onClicked: CalendarStore.copyLink(block.event.id)
                }
            }
        }
        Row {
            visible: block.fromText
            leftPadding: 50
            spacing: 5

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: G.textLong
                size: 13
                color: Theme.inkFaint
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: block.event.meetSource === "location" ? qsTrId("calendar.meetBlock.linkFoundInTheLocation") : qsTrId("calendar.meetBlock.linkFoundInTheDescription")
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
