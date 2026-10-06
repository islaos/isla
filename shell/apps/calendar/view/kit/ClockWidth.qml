// The width of the rows' time column: the widest clock time in the locale ("10:00 PM", "22:22"), at least 42.
import QtQuick
import qs.services.state
import "../../core/dates.js" as Dates

TextMetrics {
    readonly property real column: Math.max(42, Math.ceil(advanceWidth))

    font.family: Theme.font
    font.pointSize: Theme.pt(13.5)
    font.weight: Font.Bold
    text: Dates.hm(new Date(2000, 0, 1, 22, 22))
}
