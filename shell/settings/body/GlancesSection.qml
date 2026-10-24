pragma ComponentBehavior: Bound

// The settings card's Glances group: the glances' order as chips (Home only ones faded) and Edit, which enters edit mode.
import QtQuick
import qs.glances
import qs.glances.kit
import qs.services.state
import qs.settings
import qs.ui

// Gestures mock `.f-set-glances`: padding 12 12 12 16, 10 apart. The chips
// are the static glances, in IslaState.glanceOrder (temporary, live and
// Pending kinds are not in it); one on Home only is at 40%. Edit
// closes the card and opens the chips row on the pill (`editRequested`).
Reveal {
    id: section

    signal editRequested

    readonly property var ordered: {
        const defs = Glances.defs.map(d => d as GlanceDef);
        return IslaState.glanceOrder.map(id => defs.find(d => d.name === id)).filter(d => d);
    }

    width: parent ? parent.width : 0
    height: column.implicitHeight + 24
    fromScale: 0.97

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Column {
        id: column

        x: 16
        y: 12
        width: section.width - 28
        spacing: 10

        Column {
            width: parent.width
            spacing: 2

            Text {
                text: "Glances"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                // 16 px lines, as SettingRow's (the last one included).
                height: lineCount * lineHeight
                wrapMode: Text.WordWrap
                lineHeightMode: Text.FixedHeight
                lineHeight: Math.round(16 * Theme.text)
                text: "Order, and which ones show in the pill; holding the pill also edits"
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Flow {
            width: parent.width
            spacing: 6

            Repeater {
                model: section.ordered

                delegate: Chip {
                    required property GlanceDef modelData

                    glyph: modelData.glyph
                    text: modelData.label
                    opacity: modelData.name === "home" || IslaState.glancePill.includes(modelData.name) ? 1 : 0.4
                }
            }
        }

        Rectangle {
            id: edit

            width: editRow.implicitWidth + 24
            height: 30
            radius: 15
            color: editMouse.containsMouse ? Theme.fillPress : Theme.fillHover
            activeFocusOnTab: true

            Accessible.role: Accessible.Button
            Accessible.name: "Edit glances"
            Accessible.onPressAction: section.editRequested()
            Keys.onSpacePressed: section.editRequested()
            Keys.onReturnPressed: section.editRequested()
            Keys.onEnterPressed: section.editRequested()

            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                radius: 18
                color: "transparent"
                border.width: 2
                border.color: Theme.ink
                visible: edit.activeFocus
            }

            Row {
                id: editRow

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    // nf-md-pencil
                    text: String.fromCodePoint(0xF03EB)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Edit"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
            }

            MouseArea {
                id: editMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: section.editRequested()
            }
        }
    }
}
