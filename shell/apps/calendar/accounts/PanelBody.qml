// The accounts panel's content column: title, the account blocks, the other accounts, and the footer.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.accounts.panel

Column {
    id: column

    required property var host
    readonly property real reach: blocks.reach

    x: column.host.padX
    y: column.host.padTop
    width: column.host.width - 2 * column.host.padX
    spacing: 10

    PanelTitle {
        width: parent.width
        count: column.host.connected.length
        closable: !column.host.inApp
        onClose: column.host.done()
    }
    AccountBlocks {
        id: blocks

        width: parent.width
        accounts: column.host.connected
        picking: column.host.picking
        menuFor: column.host.menuFor
        added: column.host.added
        onFix: a => column.host.fix(a)
        onOpenMenu: id => column.host.menu(id)
        onOpenPicker: id => column.host.openPicker(id)
        onToggleCalendar: id => column.host.toggleCal(id)
        onAction: (a, what) => column.host.menuAction(a, what)
    }
    AvailableList {
        width: parent.width
        accounts: column.host.accounts.filter(a => !a.connected)
        visible: accounts.length > 0 && !column.host.waiting
        onShow: id => column.host.show(id)
        onEnable: id => CalendarStore.openPanel(id)
    }
    PanelFooter {
        width: parent.width
        waiting: column.host.waiting
        defaultAccount: column.host.defaultAccount
        choices: column.host.connected.filter(a => a.state === "ok")
        menuOpen: column.host.defMenu
        onAdd: column.host.addAnother()
        onCancel: column.host.waiting = false
        onToggleMenu: {
            column.host.defMenu = !column.host.defMenu;
            column.host.menuFor = "";
        }
        onSetDefault: id => column.host.setDefault(id)
    }
}
