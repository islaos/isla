pragma ComponentBehavior: Bound

// One connected account in the panel: header, the state line, its calendars with the colour picker, the merged note and its menu.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Rectangle {
    id: block

    required property var account
    property var calendars: []
    property string picking: ""
    property bool menuOpen: false
    property bool merged: false
    // How far below the block's top its open menu reaches (0 when closed).
    readonly property real reach: menuOpen ? menu.y + menu.height + 6 : 0

    signal fix
    signal eye
    signal openMenu
    signal toggleCalendar(var calendar)
    signal pick(string calendarId)
    signal recolor(string calendarId, string color)
    // "default" | "reauth" | "goa" | "disconnect"
    signal action(string what)

    implicitHeight: column.implicitHeight + 12
    radius: 18
    color: Theme.raised
    z: menuOpen ? 5 : 0

    Column {
        id: column

        x: 6
        y: 6
        width: parent.width - 12
        spacing: 2

        AccountHeader {
            width: parent.width
            account: block.account
            menuOpen: block.menuOpen
            onFix: block.fix()
            onEye: block.eye()
            onMenu: block.openMenu()
        }
        StateLine {
            width: parent.width
            account: block.account
            onOptions: block.fix()
        }
        Repeater {
            model: block.account.state === "blocked" ? [] : block.calendars

            Column {
                id: entry

                required property var modelData

                width: column.width

                CalendarRow {
                    width: parent.width
                    calendar: entry.modelData
                    on: entry.modelData.visible && !block.account.hidden
                    readOnly: entry.modelData.readOnly || block.account.state === "ics"
                    picking: block.picking === entry.modelData.id
                    onToggle: block.toggleCalendar(entry.modelData)
                    onPick: block.pick(entry.modelData.id)
                }
                Item {
                    width: parent.width
                    visible: block.picking === entry.modelData.id
                    implicitHeight: visible ? picker.implicitHeight + 8 : 0

                    ColorPicker {
                        id: picker

                        x: 32
                        y: 2
                        width: parent.width - 36
                        calendar: entry.modelData
                        onPicked: c => block.recolor(entry.modelData.id, c)
                    }
                }
            }
        }
        Rise {
            id: mergedRise

            x: 4
            width: parent.width - 8
            height: mergedNote.implicitHeight + 6
            visible: block.merged
            duration: 360
            onVisibleChanged: {
                if (visible)
                    play();
            }

            NoteBox {
                id: mergedNote

                y: 4
                width: parent.width
                radius: 12
                padX: 11
                padY: 9
                glyphSize: 15
                glyph: Icons.calMultiple
                glyphColor: Theme.accent
                face: Theme.accentTint
                text: "<font color=\"" + Theme.ink + "\"><b>Calendars merged.</b></font> " + block.account.label + "'s events join the same list, with a subtle account icon."
            }
        }
    }

    MenuPanel {
        id: menu

        anchors.right: parent.right
        anchors.rightMargin: 6
        y: 46
        width: 300
        visible: block.menuOpen
        items: [
            {
                glyph: Icons.star,
                text: "Set as default for new events",
                checked: block.account.isDefault
            },
            {
                glyph: Icons.login,
                text: "Sign in again"
            },
            {
                glyph: Icons.openInNew,
                text: "Open Online Accounts"
            },
            {
                separator: true
            },
            {
                glyph: Icons.accountRemove,
                text: "Disconnect from Isla",
                danger: true
            }
        ]
        onTriggered: i => block.action(["default", "reauth", "goa", "", "disconnect"][i])
    }
}
