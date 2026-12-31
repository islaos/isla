pragma ComponentBehavior: Bound

// A segmented control: a few labelled values (each with an optional glyph) on a fill track, the chosen one raised on the overlay in bold ink.
import QtQuick
import qs.panel.hub
import qs.services.state

// Kit "SegmentedControl": padding 4, radius 18; items 28 high, padding 0
// 12, radius 14, 12 px; track `well` with a `chipEdge` hairline; the chosen
// one a thumb on `overlay` in `ink`, bold, with a 1 px `shadow` under it in
// the light theme, that slides to the new choice on the slide spring
// (0.36 / 0.8); the others `inkDim`, `fillHover` faded in on a real hover
// (HoverFill). `options` is
// [[value, label], ...], or [value, label, glyph] for a 16 px glyph 8
// before the label (accent on the chosen one); `picked(value)` asks the owner to store it. With
// keyboard focus (Tab, or `focused` from a HubKeys owner) Left and Right
// move the choice (move()), and the accent ring shows. Off `available`
// it fades to 0.34 and takes no pointer, keys or focus.
Rectangle {
    id: seg

    property var options: []
    property var current
    property string label
    property bool focused: false
    property bool available: true
    // The options share the width the owner gives; `tight` pads them 8.
    property bool fill: false
    property bool tight: false

    signal picked(var value)

    readonly property int at: options.findIndex(o => o[0] === current)

    // Where the chosen option sits in the row (its delegate writes these).
    property real chosenX: 0
    property real chosenW: 0
    // False until the first layout, so the thumb starts under the choice
    // instead of sliding in from the left.
    property bool ready: false

    Component.onCompleted: Qt.callLater(() => seg.ready = true)

    function move(dir) {
        if (!available || !enabled)
            return;
        const i = Math.max(0, Math.min(options.length - 1, at + dir));
        if (i !== at)
            picked(options[i][0]);
    }

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 36
    radius: 18
    color: Theme.well
    opacity: available ? 1 : 0.34
    activeFocusOnTab: available

    Accessible.role: Accessible.PageTabList
    Accessible.name: label + ": " + (at >= 0 ? options[at][1] : "")
    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)

    // The light theme's hairline round the well (clear in dark).
    Rectangle {
        anchors.fill: parent
        radius: seg.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.chipEdge
    }

    HubRing {
        shown: seg.available && (seg.activeFocus || seg.focused)
        cornerRadius: seg.radius
    }

    SegmentedThumb {
        chosenX: seg.chosenX
        chosenW: seg.chosenW
        ready: seg.ready
        shown: seg.at >= 0
    }

    Row {
        id: row

        x: 4
        y: 4

        Repeater {
            model: seg.options

            delegate: SegmentedOption {
                id: option

                on: option.index === seg.at
                pad: seg.tight ? 8 : 12
                share: seg.fill ? (seg.width - 8) / seg.options.length : 0
                available: seg.available
                onPicked: value => seg.picked(value)

                Binding {
                    target: seg
                    property: "chosenX"
                    // A delegate that goes must not put an older value back.
                    value: option.x
                    when: option.on
                    restoreMode: Binding.RestoreNone
                }
                Binding {
                    target: seg
                    property: "chosenW"
                    value: option.width
                    when: option.on
                    restoreMode: Binding.RestoreNone
                }
            }
        }
    }
}
