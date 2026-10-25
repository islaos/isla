// ScrollThumb's stand-in without Isla.Scroll: the thumb placed by a QML binding each frame.
import QtQuick

// Interface of Isla.Scroll's ScrollThumb: `source` and `sourceProperty`
// (the scroll offset), `range` (content minus viewport) and `track` (the
// length it travels, its parent's height when 0); it sets its own y.
Item {
    id: thumb

    property QtObject source: null
    property string sourceProperty: "value"
    property real range: 0
    property real track: 0

    readonly property real fraction: range > 0 && source ? Math.max(0, Math.min(1, source[sourceProperty] / range)) : 0

    y: Math.round(fraction * ((track > 0 ? track : (parent ? parent.height : 0)) - height))
}
