pragma ComponentBehavior: Bound

// A tray app's menu drawn by the island, with drill-in submenus.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui
import qs.ui.scroll

// A tray app's menu drawn by the island instead of the toolkit, so every
// app's menu looks the same: an inset card of rows in the pill's black,
// separators as hairlines, checkboxes and radio items as a trailing check,
// submenus as a drill-in with a back row (the iOS way, never a cascade).
// `item` is the tray item whose menu is shown; `closed` asks the owner to
// put it away once an entry ran or the user backed out of the top level.
Item {
    id: root

    required property var item
    // Entries pushed while drilling into submenus; the top level is the
    // item's own menu.
    property var stack: []
    readonly property var current: stack.length > 0 ? stack[stack.length - 1] : (item ? item.menu : null)

    signal closed

    readonly property int rowHeight: 34
    readonly property int pad: 6

    implicitHeight: Math.min(column.implicitHeight, 12 * rowHeight) + 2 * pad

    function back() {
        if (stack.length > 0)
            stack = stack.slice(0, -1);
        else
            closed();
    }

    function activate(entry) {
        if (!entry.enabled || entry.isSeparator)
            return;
        if (entry.hasChildren) {
            stack = stack.concat([entry]);
            return;
        }
        entry.triggered();
        closed();
    }

    onItemChanged: stack = []

    QsMenuOpener {
        id: opener

        menu: root.current
    }

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.raised
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: root.pad
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column

            width: parent.width

            // Back row inside a submenu, titled with the submenu's name.
            MenuRow {
                height: root.rowHeight
                visible: root.stack.length > 0
                glyph: String.fromCodePoint(0xF0141) // nf-md-chevron_left
                label: root.stack.length > 0 ? root.stack[root.stack.length - 1].text.replace(/_/g, "") : ""
                bold: true
                onClicked: root.back()
            }

            Repeater {
                model: opener.children

                delegate: Loader {
                    id: row

                    required property var modelData

                    width: column.width
                    sourceComponent: modelData.isSeparator ? separator : entryRow

                    Component {
                        id: separator

                        Item {
                            height: 9

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 12
                                width: parent.width - 24
                                height: 1
                                color: Theme.line
                            }
                        }
                    }

                    Component {
                        id: entryRow

                        MenuRow {
                            height: root.rowHeight
                            entry: row.modelData
                            // Mnemonic underscores ("_Quit") are for menubars.
                            label: row.modelData.text.replace(/_(?!_)/g, "")
                            icon: row.modelData.icon
                            enabled: row.modelData.enabled
                            checked: row.modelData.buttonType !== QsMenuButtonType.None && row.modelData.checkState === Qt.Checked
                            radio: row.modelData.buttonType === QsMenuButtonType.RadioButton
                            drillIn: row.modelData.hasChildren
                            onClicked: root.activate(row.modelData)
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }

    component MenuRow: Item {
        id: menuRow

        property var entry: null
        property string label
        property string icon
        property string glyph
        property bool bold: false
        property bool checked: false
        property bool radio: false
        property bool drillIn: false

        signal clicked

        width: parent ? parent.width : 0
        opacity: enabled ? 1 : 0.4

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Theme.fillHover
            opacity: rowMouse.containsMouse && menuRow.enabled ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 100
                }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: trailing.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Glyph {
                visible: menuRow.glyph !== ""
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: Theme.inkDim
                text: menuRow.glyph
            }

            IconImage {
                visible: menuRow.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 16
                // Rasterized at the interface size, sharp under the island's scale.
                backer.sourceSize.width: actualSize * Theme.ui
                backer.sourceSize.height: actualSize * Theme.ui
                source: menuRow.icon
                asynchronous: true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x
                text: menuRow.label
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: menuRow.bold ? Font.Bold : Font.Normal
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }

        Glyph {
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            visible: text !== ""
            color: menuRow.checked ? Theme.accent : Theme.inkFaint
            // nf-md-check / circle_medium / chevron_right
            text: menuRow.checked ? (menuRow.radio ? String.fromCodePoint(0xF09DE) : String.fromCodePoint(0xF012C)) : menuRow.drillIn ? String.fromCodePoint(0xF0142) : ""
        }

        MouseArea {
            id: rowMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: menuRow.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (menuRow.enabled) menuRow.clicked()
        }
    }
}
