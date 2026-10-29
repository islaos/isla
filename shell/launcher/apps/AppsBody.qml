pragma ComponentBehavior: Bound

// The launcher's plain search: apps and system results in one ranked list, a calculator block on top when the query is a sum, and what to try when nothing matches.
import QtQuick
import qs.launcher.parts
import qs.launcher.calc
import qs.launcher.system
import qs.services.clipboard
import qs.services.desktop
import qs.services.launcher
import qs.services.state
import qs.ui
import qs.ui.scroll

// Before anything is typed only apps with a window are listed (the
// launcher doubles as a switcher). Results are 52 high, 4 apart, radius
// 16, the selected one on `fill` (a springing highlight). A query that
// looks like a sum ("2+2*3", "10 km in mi") also asks the calculator: its
// block sits on top and holds the selection until an arrow moves into the
// list.
LauncherBody {
    id: body

    // Only while the launcher is on screen (the toggles' bindings).
    property bool live: false

    readonly property int rowHeight: 52
    readonly property int pitch: 56
    readonly property int maxRows: 7
    readonly property bool math: Calculator.looksLikeMath(query)
    readonly property bool calcShown: math && Calculator.result !== ""
    readonly property var results: {
        const apps = AppIndex.search(query);
        const system = systemLoader.item ? (systemLoader.item as SystemResults).search(query) : [];
        return apps.concat(system).sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
    }
    // A sum still computing is not "nothing matches" yet.
    readonly property bool empty: query !== "" && results.length === 0 && !calcShown && !(math && Calculator.asked !== query)
    readonly property int rows: Math.min(results.length, maxRows)
    readonly property real listHeight: rows > 0 ? rows * pitch - 4 : 0
    contentHeight: empty ? note.implicitHeight : (calcShown ? block.implicitHeight + (rows > 0 ? 8 : 0) : 0) + listHeight
    property int selected: 0
    property bool onCalc: true

    function move(delta) {
        if (calcShown && onCalc) {
            if (delta > 0 && results.length > 0) {
                onCalc = false;
                selected = 0;
            }
            return;
        }
        if (calcShown && delta < 0 && selected === 0) {
            onCalc = true;
            return;
        }
        if (results.length === 0)
            return;
        selected = (selected + delta + results.length) % results.length;
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    // A sum still waiting for its first answer is copied once it is back,
    // as the block would be (nothing is copied if qalc cannot read it).
    function activate() {
        const pending = math && Calculator.asked !== query;
        if (onCalc && (calcShown || pending)) {
            Calculator.copy(query, result => Clipboard.copyText(result, () => IslaState.closeLauncher()));
            return;
        }
        open(selected);
    }

    function open(index) {
        const result = results[index];
        if (!result)
            return;
        if (result.system) {
            if (result.system.tile)
                result.system.tile.toggle();
            else
                result.system.act(IslaState.launcherScreen);
        } else if (result.app) {
            result.app.openRequested(IslaState.launcherScreen);
            IslaState.closeLauncher();
        } else {
            IslaState.launch(result.entry);
        }
    }

    onResultsChanged: {
        selected = 0;
        onCalc = true;
        list.positionViewAtBeginning();
        highlight.snap();
    }
    onQueryChanged: Calculator.ask(math ? query : "")
    Component.onDestruction: Calculator.ask("")

    Loader {
        id: systemLoader

        // Not on the empty first frame: search("") finds nothing anyway.
        active: body.live && body.query !== ""
        sourceComponent: SystemResults {}
    }

    CalcBlock {
        id: block

        width: parent.width
        visible: body.calcShown
        current: body.onCalc
        onClicked: {
            body.onCalc = true;
            body.activate();
        }
    }

    Spring {
        id: highlight

        target: body.selected * body.pitch
        response: 0.3
        dampingFraction: 0.82
    }

    ListView {
        id: list

        y: body.calcShown ? block.implicitHeight + 8 : 0
        width: parent.width
        height: body.listHeight
        model: body.results
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // Declared children land in the content item, under the rows, and
        // keep their binding (ListView's own highlight would be moved by
        // the view).
        Rectangle {
            y: highlight.value
            z: -1
            width: list.width
            height: body.rowHeight
            radius: 16
            color: Theme.fill
            visible: !(body.calcShown && body.onCalc)
        }

        delegate: Item {
            id: cell

            required property var modelData
            required property int index

            width: list.width
            height: body.rowHeight

            Loader {
                anchors.fill: parent
                sourceComponent: cell.modelData.system ? systemRow : appRow
            }

            Component {
                id: appRow

                AppRow {
                    modelData: cell.modelData
                    current: cell.index === body.selected && !(body.calcShown && body.onCalc)
                    onHovered: {
                        body.onCalc = false;
                        body.selected = cell.index;
                    }
                    onClicked: body.open(cell.index)
                }
            }

            Component {
                id: systemRow

                SystemRow {
                    modelData: cell.modelData
                    onHovered: {
                        body.onCalc = false;
                        body.selected = cell.index;
                    }
                    onClicked: body.open(cell.index)
                }
            }
        }

        EdgeScroll {}
    }

    Note {
        id: note

        width: parent.width
        visible: body.empty
        text: "Nothing matches \u201c" + body.query + "\u201d. Start with = to calculate, : for emoji or > for the clipboard."
    }
}
