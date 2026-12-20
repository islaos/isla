// The lead of the Calendar row: a glyph (spinning while loading) or the event's dot.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import qs.ui

// 14 x 16 slot; `m` is the glance model of glance.js. A call draws a
// success ring behind its dot, a hollow event an outlined dot.
Item {
    id: root

    required property var m
    readonly property bool glyphLead: m.glyph !== undefined

    width: 14
    height: 16

    Glyph {
        id: lead

        anchors.centerIn: parent
        visible: root.glyphLead
        size: 15
        color: root.m.mode === "allday" ? root.m.glyphColor : Theme.inkDim
        text: root.m.mode === "signedOut" ? CalGlyph.calAccount : root.m.mode === "loading" ? CalGlyph.calSync : (root.m.glyph || CalGlyph.calBlank)

        RotationAnimation on rotation {
            running: root.m.mode === "loading" && lead.visible && !Theme.reducedMotion
            loops: Animation.Infinite
            from: 0
            to: 360
            duration: 1200
        }
    }
    Rectangle {
        anchors.centerIn: parent
        visible: root.m.mode === "call"
        width: 14
        height: 14
        radius: 7
        color: Theme.successTint
    }
    Rectangle {
        anchors.centerIn: parent
        visible: !root.glyphLead
        width: 8
        height: 8
        radius: 4
        color: root.m.hollow ? "transparent" : root.m.mode === "call" ? Theme.success : (root.m.color || Theme.accent)
        border.width: root.m.hollow ? 2 : 0
        border.color: Theme.inkDim
    }
}
