// One row of a PickMenu: a group header, a separator, a foot note, or a pickable row (dot or glyph, label, tag, check or hint).
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: item

    property var row: ({})
    property bool lit: false
    readonly property bool header: row.title !== undefined
    readonly property bool separator: row.separator === true
    readonly property bool foot: row.foot !== undefined
    readonly property bool off: row.enabled === false
    readonly property color ink: lit ? Theme.inkOnAccent : row.danger ? Theme.danger : Theme.ink

    signal hover
    signal pick

    height: separator ? 11 : header ? 26 : foot ? footText.implicitHeight + 8 : 32

    Rectangle {
        visible: item.separator
        anchors.verticalCenter: parent.verticalCenter
        x: 8
        width: parent.width - 16
        height: 1
        color: Theme.border
    }

    Row {
        visible: item.header
        x: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: (item.row.glyph || "") !== ""
            text: item.row.glyph || ""
            size: 13
            color: Theme.inkFaint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: item.row.title || ""
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: item.row.sub || ""
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Text {
        id: footText

        visible: item.foot
        x: 10
        y: 4
        width: Math.min(260, parent.width - 20)
        text: item.row.foot || ""
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        lineHeight: 15
        lineHeightMode: Text.FixedHeight
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Rectangle {
        visible: !item.header && !item.separator && !item.foot
        anchors.fill: parent
        radius: 10
        color: item.lit ? Theme.accent : "transparent"
        opacity: item.off ? 0.4 : 1

        Rectangle {
            visible: item.row.dot !== undefined
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 10
            height: 10
            radius: 5
            color: item.row.dot || "transparent"
        }
        Glyph {
            visible: item.row.dot === undefined
            x: 9
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            text: item.row.glyph || ""
            size: 15
            color: item.ink
        }
        Row {
            x: 38
            width: parent.width - x - trail.width - 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                width: Math.min(implicitWidth, parent.width - (tag.visible ? tag.width + 8 : 0))
                anchors.verticalCenter: parent.verticalCenter
                text: item.row.text || ""
                elide: Text.ElideRight
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                font.weight: item.row.checked === true ? Font.Bold : Font.Normal
                color: item.ink
                renderType: Theme.textRendering
            }
            Rectangle {
                id: tag

                visible: (item.row.tag || "") !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: tagText.implicitWidth + 10
                height: 16
                radius: 6
                color: item.lit ? Qt.alpha(Theme.inkOnAccent, 0.18) : Theme.accentTint

                Text {
                    id: tagText

                    anchors.centerIn: parent
                    text: item.row.tag || ""
                    font.family: Theme.font
                    font.pointSize: Theme.pt(10.5)
                    font.weight: Font.Bold
                    color: item.lit ? Theme.inkOnAccent : Theme.accent
                    renderType: Theme.textRendering
                }
            }
        }
        Text {
            id: trail

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: item.row.checked === true ? Theme.glyph.check : (item.row.hint || "")
            font.family: item.row.checked === true ? Theme.iconFont : Theme.font
            font.pointSize: item.row.checked === true ? 11.25 : Theme.pt(11.5)
            color: item.ink
            opacity: item.row.checked === true ? 1 : 0.55
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !item.header && !item.separator && !item.foot && !item.off
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: item.hover()
        onClicked: item.pick()
    }
}
