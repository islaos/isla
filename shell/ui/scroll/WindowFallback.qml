// RowWindow's stand-in without Isla.Scroll: the same row window and index key, followed by QML bindings each frame.
import QtQuick

// Interface of Isla.Scroll's RowWindow (packages/isla-native/scroll):
// `tops` (every row's y, then the total), `keys` (one per row), `source`
// and `sourceProperty` (the scroll offset), `viewport`, `buffer` and an
// optional `content` moved to -position; out: position, first, last, key,
// moving, atStart, atEnd, rowAt(y), topOf(row).
QtObject {
    id: win

    property var tops: []
    property var keys: []
    property QtObject source: null
    property string sourceProperty: "value"
    property real viewport: 0
    property real buffer: 0
    property Item content: null

    readonly property real position: source ? source[sourceProperty] : 0
    readonly property int rows: Math.max(0, tops.length - 1)
    readonly property real total: rows > 0 ? tops[rows] : 0
    readonly property int first: rows > 0 ? rowAt(position - buffer) : 0
    readonly property int last: rows > 0 ? rowAt(position + viewport + buffer) : -1
    readonly property string key: rows > 0 && keys.length === rows ? keys[rowAt(position + 1)] : ""
    readonly property bool atStart: position <= 1
    readonly property bool atEnd: position >= total - viewport - 1
    property bool moving: false

    readonly property Timer _still: Timer {
        interval: 700
        onTriggered: win.moving = false
    }

    function rowAt(y: real): int {
        if (rows === 0)
            return -1;
        let lo = 0;
        let hi = rows - 1;
        while (lo < hi) {
            const mid = (lo + hi + 1) >> 1;
            if (tops[mid] <= y)
                lo = mid;
            else
                hi = mid - 1;
        }
        return lo;
    }

    function topOf(row: int): real {
        return rows === 0 ? 0 : tops[Math.max(0, Math.min(rows - 1, row))];
    }

    onPositionChanged: {
        if (content)
            content.y = -position;
        moving = true;
        _still.restart();
    }
    onContentChanged: if (content)
        content.y = -position
}
