// The app's 30 px status line: sync state (synced, offline, an account problem with its fix, syncing, signed out) and key hints.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "lib/status-line.js" as Lines

Item {
    id: status

    // The account to fix: Sign in (reauth) or See options (blocked).
    signal fixWanted(var account)

    // An event is selected: the hints switch to its keys.
    property bool selected: false

    readonly property var accounts: CalendarStore.connected
    readonly property var bad: accounts.filter(a => a.state !== "ok")
    readonly property int ago: CalendarStore.syncedAt ? Math.max(0, Math.round((Clock.now - CalendarStore.syncedAt) / 60000)) : 1
    // { glyph, text, warn, fix, after } (status-line.js)
    readonly property var line: Lines.line(CalendarStore, accounts, bad, ago)

    height: 30

    Row {
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            text: status.line.glyph
            size: 14
            color: status.line.warn ? Theme.danger : status.line.faint ? Theme.inkFaint : Theme.inkDim

            // Only while the line is on screen: on Qt's animation timer a
            // loop makes every window draw each frame (docs/qt.md), and
            // the calendar stays loaded, hidden, while it syncs.
            RotationAnimation on rotation {
                running: !!status.line.spin && icon.visible && !Theme.reducedMotion
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 1200
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: status.line.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: status.line.warn ? Theme.danger : status.line.faint ? Theme.inkFaint : Theme.inkDim
            renderType: Theme.textRendering
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!status.line.fix
            width: fixText.implicitWidth + 16
            height: 22
            radius: 11
            color: fixMouse.containsMouse ? Theme.fillHover : Theme.fill

            Text {
                id: fixText

                anchors.centerIn: parent
                text: status.line.fix || ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            MouseArea {
                id: fixMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: status.fixWanted(status.line.account)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !!status.line.after
            text: status.line.after || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Repeater {
            model: status.selected ? [
                {
                    keys: ["E"],
                    text: qsTrId("calendar.statusLine.edit")
                },
                {
                    // i18n: not text
                    keys: ["Del"],
                    text: qsTrId("calendar.statusLine.delete")
                },
                {
                    keys: ["J"],
                    text: qsTrId("calendar.statusLine.join")
                },
                {
                    // i18n: not text
                    keys: ["Esc"],
                    text: qsTrId("calendar.statusLine.deselect")
                }
            ] : [
                {
                    keys: ["N"],
                    text: qsTrId("calendar.statusLine.new")
                },
                {
                    keys: ["T"],
                    text: qsTrId("calendar.statusLine.today")
                },
                {
                    keys: ["1", "2", "3"],
                    text: qsTrId("calendar.statusLine.views")
                },
                {
                    // i18n: not text
                    keys: ["Esc"],
                    text: qsTrId("calendar.statusLine.close")
                }
            ]

            KeyHint {
                required property var modelData

                keys: modelData.keys
                text: modelData.text
            }
        }
    }
}
