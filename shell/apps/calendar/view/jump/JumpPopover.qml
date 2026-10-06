// The "Go to" popover (288, overlay surface, radius 16): mini month, a date field with a live preview, Today and key hints.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "jump-parse.js" as Parse
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Rectangle {
    id: popover

    required property var view

    property date shown: Days.monthStart(view.day)
    readonly property var target: Parse.parse(view.jumpQuery, Clock.now)
    readonly property int targetCount: target ? CalendarStore.eventsOn(target.date).length : 0

    function go(date) {
        view.jump(date);
    }

    // Keys while it is open: T goes to today when the field is not focused.
    function handleKey(event) {
        if (event.key === Qt.Key_T && !input.activeFocus) {
            go(Clock.now);
            return true;
        }
        return false;
    }

    implicitWidth: 288
    implicitHeight: column.implicitHeight + 22
    radius: 16
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border

    onTargetChanged: {
        if (target && (target.date.getMonth() !== shown.getMonth() || target.date.getFullYear() !== shown.getFullYear()))
            shown = Days.monthStart(target.date);
    }
    Component.onCompleted: input.forceActiveFocus()

    Column {
        id: column

        x: 12
        y: 10
        width: parent.width - 24
        spacing: 8

        Row {
            width: parent.width
            height: 28

            Text {
                width: parent.width - 56
                leftPadding: 4
                anchors.verticalCenter: parent.verticalCenter
                text: Days.monthTitle(popover.shown)
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            CircleButton {
                diameter: 28
                quiet: true
                glyph: G.chevronLeft
                glyphSize: 15
                label: "Previous month"
                onClicked: popover.shown = Days.monthStart(popover.shown, -1)
            }
            CircleButton {
                diameter: 28
                quiet: true
                glyph: G.chevronRight
                glyphSize: 15
                label: "Next month"
                onClicked: popover.shown = Days.monthStart(popover.shown, 1)
            }
        }

        MiniMonth {
            width: parent.width
            month: popover.shown
            viewDay: popover.view.day
            target: popover.target ? popover.target.date : null
            onPicked: day => popover.go(day)
        }

        Rectangle {
            width: parent.width
            height: 36
            radius: 18
            color: Theme.fill
            border.width: input.activeFocus ? 1.5 : 0
            border.color: Theme.accent

            Glyph {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: G.calArrowRight
                size: 17
                color: Theme.inkDim
            }
            TextInput {
                id: input

                x: 41
                width: parent.width - x - 14
                anchors.verticalCenter: parent.verticalCenter
                text: popover.view.jumpQuery
                font.family: Theme.font
                font.pointSize: Theme.pt(13.5)
                color: Theme.ink
                selectionColor: Theme.accentTint
                clip: true
                onTextEdited: popover.view.jumpQuery = text
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (popover.target)
                            popover.go(popover.target.date);
                        event.accepted = true;
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: "Go to…"
                    font: input.font
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }

        JumpPreview {
            width: parent.width
            query: popover.view.jumpQuery
            target: popover.target
            count: popover.targetCount
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.line
        }

        Item {
            width: parent.width
            height: 28

            PillButton {
                small: true
                glyph: G.calToday
                text: "Today"
                key: "T"
                onClicked: popover.go(Clock.now)
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                KeyHint {
                    keys: ["Enter"]
                    text: "go"
                }
                KeyHint {
                    keys: ["Esc"]
                    text: "close"
                }
            }
        }
    }
}
