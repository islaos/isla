pragma ComponentBehavior: Bound

// The week grid's hour rules and labels, one row per hour and a closing rule.
import QtQuick
import qs.services.state
import "week-layout.js" as Layout
import "../calendar-days.js" as Days

Item {
    anchors.fill: parent

    Repeater {
        model: Layout.H1 - Layout.H0

        Item {
            required property int index

            y: index * Layout.HH
            width: parent.width
            height: Layout.HH

            Rectangle {
                x: 44
                width: parent.width - 44
                height: 1
                color: Theme.line
            }
            Text {
                visible: parent.index > 0
                anchors.right: parent.left
                anchors.rightMargin: -36
                anchors.verticalCenter: parent.top
                text: Days.hourLabel(Layout.H0 + parent.index)
                font.family: Theme.font
                font.pointSize: Theme.pt(10.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
    Rectangle {
        x: 44
        anchors.bottom: parent.bottom
        width: parent.width - 44
        height: 1
        color: Theme.line
    }

    Rectangle {
        x: 44
        anchors.bottom: parent.bottom
        width: parent.width - 44
        height: 1
        color: Theme.line
    }
}
