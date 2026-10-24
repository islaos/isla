// A place for one live graph: the Sparkline (Graphs.graph) loaded into it, or nothing when Isla.Graph is missing, so the numbers beside it still show.
import QtQuick

// `history` is one of Sampler's ({ values, peak }); `count` how many of
// its last samples span the width. Hidden while there is no module, so
// a Row closes the gap.
Loader {
    id: slot

    property var history: ({
            values: [],
            peak: 0
        })
    property int count: 40
    property real ceiling: 100
    property color lineColor: "black"
    property color fillColor: "transparent"

    active: Graphs.ok
    visible: Graphs.ok
    sourceComponent: Graphs.ok ? Graphs.graph : null

    onLoaded: {
        item.values = Qt.binding(() => slot.history.values);
        item.count = Qt.binding(() => slot.count);
        item.ceiling = Qt.binding(() => slot.ceiling);
        item.lineColor = Qt.binding(() => slot.lineColor);
        item.fillColor = Qt.binding(() => slot.fillColor);
    }
}
