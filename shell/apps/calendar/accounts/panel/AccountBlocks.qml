pragma ComponentBehavior: Bound

// The panel's column of connected account blocks, wired to the store; reports how low an open account menu reaches.
import QtQuick
import qs.apps.calendar

Column {
    id: blocks

    property var accounts: []
    property string picking: ""
    property string menuFor: ""
    property string added: ""
    // Below the column's top: the bottom of the open account menu, or 0.
    readonly property real reach: {
        for (let i = 0; i < repeater.count; i++) {
            const b = repeater.itemAt(i) as AccountBlock;
            if (b && b.reach > 0)
                return y + b.y + b.reach;
        }
        return 0;
    }

    signal fix(var account)
    signal openMenu(string accountId)
    signal openPicker(string calendarId)
    signal toggleCalendar(string calendarId)
    signal action(var account, string what)

    spacing: 10

    Repeater {
        id: repeater

        model: blocks.accounts

        AccountBlock {
            required property var modelData

            width: blocks.width
            account: modelData
            calendars: CalendarStore.calendars.filter(c => c.accountId === modelData.id)
            picking: blocks.picking
            menuOpen: blocks.menuFor === modelData.id
            merged: blocks.added === modelData.id
            onFix: blocks.fix(modelData)
            onEye: CalendarStore.setHidden(modelData.id, !modelData.hidden)
            onOpenMenu: blocks.openMenu(modelData.id)
            onToggleCalendar: c => blocks.toggleCalendar(c.id)
            onPick: id => blocks.openPicker(id)
            onRecolor: (id, color) => CalendarStore.setCalendarColor(id, color)
            onAction: what => blocks.action(modelData, what)
        }
    }
}
