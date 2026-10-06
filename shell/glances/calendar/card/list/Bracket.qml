// One list item's piece of an overlap bracket: the thin danger connector left of a cluster's bars, from the first bar's top to the last bar's bottom.
import QtQuick
import qs.services.state

// 1.5 px danger at 0.7, 2 px left of the bars (the owner sets x: 53 with
// the 40 px time column), radius 4 on the left.
// "first" caps it at the first row's bar top (y 10), "mid" runs the item's
// whole height (a middle row, an open peek), "last" ends at the last row's
// bar bottom (y 30). The clip hides the outline's other sides.
Item {
    id: bracket

    // "first" | "mid" | "last" | ""
    property string part

    visible: part !== ""
    opacity: 0.7
    y: part === "first" ? 10 : 0
    width: 5
    height: !parent ? 0 : part === "first" ? parent.height - 10 : part === "last" ? 30 : parent.height
    clip: true

    Rectangle {
        y: bracket.part === "first" ? 0 : -10
        width: 15
        height: bracket.part === "last" ? 40 : bracket.height + (bracket.part === "mid" ? 20 : 10)
        radius: bracket.part === "mid" ? 0 : 4
        color: "transparent"
        border.width: 1.5
        border.color: Theme.danger
    }
}
