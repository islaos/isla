// The Calendar row in the pill (32): a lead dot or glyph, the short title, "when" in the accent, the rest, trailing marks and the fuse.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.kit
import qs.services.calendar
import qs.services.state
import qs.ui
import "glance.js" as Glance

// calendar-final SPEC 5.1 (mock .cg): padding 0 16 0 14, gap 8, 13.5 px,
// width = content (min 180, title elided at 230). Modes next, meeting,
// allday, empty, call, loading, signedOut (glance.js). Trailing marks:
// "invite", the account mark, cloud_off offline, account_alert in danger
// (reauth or blocked). A running event without a link draws a 2 px fuse
// 16 px from each end, 3 px above the bottom.
GlanceRow {
    id: row

    readonly property var m: Glance.glance(Calendar, AgendaClock.now)
    readonly property bool glyphLead: m.glyph !== undefined
    readonly property var notice: Calendar.notice
    readonly property bool hasInvite: m.invite === true
    readonly property bool hasMark: m.event !== undefined && Calendar.multiAccount
    readonly property bool offline: Calendar.status === "offline"
    readonly property bool hasAlert: notice !== null && (notice.kind === "reauth" || notice.kind === "blocked")

    implicitWidth: Math.max(180, line.implicitWidth + 30 + 2)
    implicitHeight: 32

    Row {
        id: line

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 16

            Glyph {
                id: lead

                anchors.centerIn: parent
                visible: row.glyphLead
                size: 15
                color: row.m.mode === "allday" ? row.m.glyphColor : Theme.inkDim
                text: row.m.mode === "signedOut" ? CalGlyph.calAccount : row.m.mode === "loading" ? CalGlyph.calSync : (row.m.glyph || CalGlyph.calBlank)

                RotationAnimation on rotation {
                    running: row.m.mode === "loading" && lead.visible && !Theme.reducedMotion
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 1200
                }
            }
            Rectangle {
                anchors.centerIn: parent
                visible: row.m.mode === "call"
                width: 14
                height: 14
                radius: 7
                color: Theme.successTint
            }
            Rectangle {
                anchors.centerIn: parent
                visible: !row.glyphLead
                width: 8
                height: 8
                radius: 4
                color: row.m.hollow ? "transparent" : row.m.mode === "call" ? Theme.success : (row.m.color || Theme.accent)
                border.width: row.m.hollow ? 2 : 0
                border.color: Theme.inkDim
            }
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 230)
            elide: Text.ElideRight
            size: 13.5
            bold: row.m.mode !== "empty" && row.m.mode !== "allday"
            text: row.m.title
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            size: 13.5
            bold: row.m.mode !== "signedOut"
            tnum: true
            color: row.m.mode === "call" ? Theme.success : Theme.accent
            text: row.m.when || ""
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            size: 13.5
            tnum: true
            color: Theme.inkFaint
            text: row.m.rest || ""
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            visible: row.hasInvite || row.hasMark || row.offline || row.hasAlert

            Tag {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.hasInvite
                glance: true
                text: "invite"
            }
            AccountMark {
                anchors.verticalCenter: parent.verticalCenter
                event: row.m.event || null
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.offline
                size: 14
                color: Theme.inkFaint
                text: CalGlyph.cloudOff
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.hasAlert
                size: 14
                color: Theme.danger
                text: CalGlyph.accountAlert
            }
        }
    }

    // The fuse: elapsed time of a running event without a link.
    Rectangle {
        x: 16
        y: parent.height - 3 - height
        width: parent.width - 32
        height: 2
        radius: 1
        visible: row.m.progress !== undefined
        color: Theme.fill

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, row.m.progress || 0))
            height: 2
            radius: 1
            color: Theme.inkDim
        }
    }
}
