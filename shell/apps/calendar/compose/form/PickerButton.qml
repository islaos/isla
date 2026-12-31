// The form's 44 px "Account and calendar" button: colour dot, calendar (and Default), "account · email", the account mark and a chevron.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.ui
import "../glyphs.js" as G
import "../targets.js" as Targets

Rectangle {
    id: button

    property string calendarId
    readonly property var calendar: CalendarStore.revision >= 0 && calendarId ? CalendarStore.calendar(calendarId) : null
    readonly property var account: calendar ? CalendarStore.account(calendar.accountId) : null
    readonly property bool isDefault: calendar !== null && Targets.defaultCalendarId(CalendarStore) === calendar.id

    signal clicked

    implicitHeight: Math.max(44, texts.implicitHeight + 12)
    radius: 14
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    Accessible.role: Accessible.ComboBox
    Accessible.name: qsTrId("calendar.pickerButton.accountAndCalendar")

    Rectangle {
        id: dot

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 10
        height: 10
        radius: 5
        color: button.calendar ? button.calendar.color : Theme.inkFaint
    }
    Column {
        id: texts

        anchors.left: dot.right
        anchors.leftMargin: 10
        anchors.right: trail.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Row {
            width: parent.width
            spacing: 6

            Text {
                width: Math.min(implicitWidth, parent.width - (tag.visible ? tag.width + 6 : 0))
                anchors.verticalCenter: parent.verticalCenter
                text: button.calendar ? button.calendar.name : qsTrId("calendar.pickerButton.chooseACalendar")
                elide: Text.ElideRight
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Rectangle {
                id: tag

                visible: button.isDefault
                anchors.verticalCenter: parent.verticalCenter
                width: tagText.implicitWidth + 12
                height: tagText.implicitHeight + 2
                radius: 6
                color: Theme.accentTint

                Text {
                    id: tagText

                    anchors.centerIn: parent
                    text: qsTrId("calendar.pickerButton.default")
                    font.family: Theme.font
                    font.pointSize: Theme.pt(10.5)
                    font.weight: Font.Bold
                    color: Theme.accent
                    renderType: Theme.textRendering
                }
            }
        }
        Text {
            width: parent.width
            text: button.account ? button.account.label + " · " + button.account.email : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    Row {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: button.account ? button.account.glyph : ""
            size: 13
            color: Theme.inkFaint
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: G.chevronDown
            size: 16
            color: Theme.inkFaint
        }
    }
    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
