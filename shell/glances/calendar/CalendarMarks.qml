// The trailing marks of the Calendar row: the invite tag, the account mark, offline and alert glyphs.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui

// Shown only when one applies; `m` is the glance model of glance.js.
Row {
    id: root

    required property var m
    required property bool hasInvite
    required property bool hasMark
    required property bool offline
    required property bool hasAlert

    spacing: 6
    visible: hasInvite || hasMark || offline || hasAlert

    Tag {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasInvite
        glance: true
        text: qsTrId("glances.calendarMarks.invite")
    }
    AccountMark {
        anchors.verticalCenter: parent.verticalCenter
        event: root.m.event || null
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.offline
        size: 14
        color: Theme.inkFaint
        text: CalGlyph.cloudOff
    }
    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasAlert
        size: 14
        color: Theme.danger
        text: CalGlyph.accountAlert
    }
}
