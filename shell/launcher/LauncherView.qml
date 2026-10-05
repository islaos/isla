// The launcher activity: a search capsule that lists matching apps and focuses or launches them.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.pill
import qs.services.desktop
import qs.services.state
import qs.ui

// The island as a launcher. It opens as a bare search capsule listing the
// apps that already have a window, and grows a row per match while typing.
// Enter hands the entry to hypr-focus-or-launch, so an open app is focused
// instead of started twice; the selected row says which will happen. The
// island's own apps (WhatsApp, Spotify) match by name too and open their
// view here.
Activity {
    id: launcher

    name: "launcher"
    priority: 100
    keyboard: true
    radius: 28
    onDismissRequested: IslaState.closeLauncher()

    readonly property int searchHeight: 56
    readonly property int rowHeight: 46
    readonly property int maxRows: 7
    readonly property int inset: 8
    readonly property string query: input.text.trim()
    readonly property var results: shown ? AppIndex.search(input.text) : []
    readonly property bool empty: query !== "" && results.length === 0
    readonly property int rows: empty ? 1 : Math.min(results.length, maxRows)
    property int selected: 0

    implicitWidth: 580
    implicitHeight: searchHeight + (rows > 0 ? rows * rowHeight + inset + 2 : 0)

    function move(delta) {
        if (results.length === 0)
            return;
        selected = (selected + delta + results.length) % results.length;
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    function activate(index) {
        if (index < 0 || index >= results.length)
            return;
        const result = results[index];
        if (result.app) {
            result.app.openRequested(IslaState.launcherScreen);
            IslaState.closeLauncher();
        } else {
            IslaState.launch(result.entry);
        }
    }

    onResultsChanged: {
        selected = 0;
        list.positionViewAtBeginning();
    }

    onShownChanged: {
        if (shown) {
            input.text = "";
            selected = 0;
            highlightY.snap();
            input.forceActiveFocus();
        }
    }

    Reveal {
        shown: launcher.shown
        delay: 40
        width: parent.width
        height: launcher.searchHeight
        fromScale: 0.97

        Glyph {
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            size: 19
            color: Theme.inkDim
            text: Theme.glyph.search
        }

        TextInput {
            id: input

            x: 52
            width: parent.width - x - 22
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.font
            font.pixelSize: 18
            color: Theme.ink
            selectionColor: Qt.alpha(Theme.accent, 0.45)
            selectedTextColor: Theme.ink
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
            }
            clip: true
            focus: true
            Accessible.name: "Search apps"

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (event.key === Qt.Key_Escape) {
                    IslaState.closeLauncher();
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    launcher.activate(launcher.selected);
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && (event.key === Qt.Key_N || event.key === Qt.Key_J))) {
                    launcher.move(1);
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && (event.key === Qt.Key_P || event.key === Qt.Key_K))) {
                    launcher.move(-1);
                } else {
                    return;
                }
                event.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search apps"
                font: input.font
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }
        }
    }

    Spring {
        id: highlightY

        target: launcher.selected * launcher.rowHeight
        response: 0.3
        dampingFraction: 0.82
    }

    Reveal {
        shown: launcher.shown && launcher.rows > 0
        delay: 90
        x: launcher.inset
        y: launcher.searchHeight
        width: parent.width - 2 * launcher.inset
        height: launcher.rows * launcher.rowHeight
        fromScale: 0.98
        transformOrigin: Item.Top

        ListView {
            id: list

            anchors.fill: parent
            visible: !launcher.empty
            model: launcher.results
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            // Declared children land in the content item, under the rows,
            // and keep their binding: ListView's own highlight would have its
            // position overwritten by the view.
            Rectangle {
                y: highlightY.value
                z: -1
                width: list.width
                height: launcher.rowHeight
                radius: 18
                color: Qt.alpha(Theme.accent, 0.2)
            }

            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool current: index === launcher.selected

                width: list.width
                height: launcher.rowHeight

                // Already has a window: Enter will switch to it.
                Rectangle {
                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5
                    height: 5
                    radius: 2.5
                    color: Theme.accent
                    visible: row.modelData.open
                }

                IconImage {
                    id: icon

                    readonly property var app: row.modelData.app

                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 28
                    visible: source != ""
                    source: app === null ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : app.iconSource
                    asynchronous: true
                }

                // An island app the icon theme lacks: its glyph on the
                // island's fill, the size of an icon.
                Rectangle {
                    anchors.fill: icon
                    radius: width / 2
                    color: Theme.fill
                    visible: icon.app !== null && icon.app.iconSource === ""

                    Glyph {
                        anchors.centerIn: parent
                        size: 16
                        text: icon.app !== null ? icon.app.glyph : ""
                    }
                }

                Text {
                    id: name

                    x: icon.x + icon.width + 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, action.x - x - 12)
                    elide: Text.ElideRight
                    text: row.modelData.name
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }

                Text {
                    x: name.x + name.width + 10
                    anchors.baseline: name.baseline
                    width: Math.max(0, action.x - x - 12)
                    elide: Text.ElideRight
                    text: row.modelData.detail
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }

                Row {
                    id: action

                    x: parent.width - width - 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    opacity: row.current ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 140
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.app !== null ? "Open in the island" : row.modelData.open ? "Switch to window" : "Open"
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 14
                        color: Theme.inkDim
                        text: Theme.glyph.enter
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // Only real pointer motion selects, so a list scrolling
                    // under a resting cursor doesn't steal the selection.
                    onPositionChanged: launcher.selected = row.index
                    onClicked: launcher.activate(row.index)
                }
            }
        }

        Text {
            x: 16
            height: launcher.rowHeight
            visible: launcher.empty
            verticalAlignment: Text.AlignVCenter
            text: "No apps match \u201c" + launcher.query + "\u201d"
            font.family: Theme.font
            font.pixelSize: 14
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }
}
