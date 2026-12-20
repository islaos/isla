// The event card of the delete sheet: colour bar, title, day and time, and the calendar with its account mark.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui
import "../../core/dates.js" as Dates

Rectangle {
    id: card

    required property var event

    implicitHeight: Math.max(52, texts.implicitHeight + 16)
    radius: 14
    color: Theme.fill

    Rectangle {
        x: 12
        y: 8
        width: 4
        height: parent.height - 16
        radius: 2
        color: card.event.color
    }
    Column {
        id: texts

        anchors.left: parent.left
        anchors.leftMargin: 26
        anchors.right: where.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: card.event.title
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(13.5)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: Dates.dayLabel(card.event.start, Clock.now) + ", " + Dates.span(card.event)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
    Row {
        id: where

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: card.event.color
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: card.event.calendar
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: card.event.accountGlyph || ""
            size: 13
            color: Theme.inkFaint
        }
    }
}
