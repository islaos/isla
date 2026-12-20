pragma ComponentBehavior: Bound

// One result in the launcher's list: an app row or a system row, selected on hover and opened on click.
import QtQuick
import qs.launcher.system

// The list's delegate (AppsBody). The row says what it is from its
// result; a hover moves the selection off the calculator block, a click
// opens, a right click asks the body for the row's menu.
Item {
    id: cell

    required property var modelData
    required property int index
    // The AppsBody this row belongs to.
    required property var body

    readonly property bool lit: index === body.selected && !(body.calcShown && body.onCalc)

    height: body.rowHeight

    function hover() {
        body.onCalc = false;
        body.selected = index;
    }

    function menu(row, x, y) {
        body.selected = index;
        body.menuRequested(body.menuOf(index), row, x, y);
    }

    Loader {
        anchors.fill: parent
        sourceComponent: cell.modelData.system ? systemRow : appRow
    }

    Component {
        id: appRow

        AppRow {
            id: appItem

            modelData: cell.modelData
            current: cell.lit
            onHovered: cell.hover()
            onClicked: cell.body.open(cell.index)
            onMenuRequested: (x, y) => cell.menu(appItem, x, y)
        }
    }

    Component {
        id: systemRow

        SystemRow {
            id: sysItem

            modelData: cell.modelData
            onHovered: cell.hover()
            onClicked: cell.body.open(cell.index)
            onMenuRequested: (x, y) => cell.menu(sysItem, x, y)
        }
    }
}
