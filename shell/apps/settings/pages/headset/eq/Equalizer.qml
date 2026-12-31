pragma ComponentBehavior: Bound

// The bands as vertical sliders over a zero line, with one curve through the thumbs that flows as they travel.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// `control` is the headset's bands control; `picked(values)` asks for all
// of them. `focusIndex` is the band the keys hold, -1 for none.
Item {
    id: graph

    property var control: null
    property int focusIndex: -1

    readonly property var values: control?.values ?? []
    readonly property int count: values.length
    readonly property real low: control?.min ?? -6
    readonly property real high: control?.max ?? 6
    readonly property real gutter: 4 + (width < 500 ? 24 : 30)
    readonly property real column: count > 0 ? (width - gutter - 8) / count : 0
    // Where the thumbs' 144 px tracks start, under the numbers.
    readonly property real head: 18
    // The curve's points: each band's sprung level.
    readonly property var points: Array.from({
        length: bands.count
    }, (_, i) => Qt.point(gutter + (i + 0.5) * column, head + place((bands.itemAt(i) as BandSlider)?.shown ?? 0)))

    signal picked(var next)

    // A value's place on a track.
    function place(value) {
        return 8 + (high - value) / (high - low || 1) * 128;
    }

    function take(i, value) {
        const next = values.slice();
        next[i] = value;
        picked(next);
    }

    function nudge(i, dir) {
        (bands.itemAt(i) as BandSlider)?.nudge(dir);
    }

    width: parent ? parent.width : 0
    implicitHeight: 188

    Repeater {
        model: [[graph.high, "+" + graph.high], [0, qsTrId("settings.headsetPage.zeroDb")], [graph.low, "" + graph.low]]

        delegate: Text {
            required property var modelData

            width: graph.gutter - 2
            y: graph.head + graph.place(modelData[0]) - height / 2
            horizontalAlignment: Text.AlignRight
            text: modelData[1]
            font.family: Theme.font
            font.pixelSize: Theme.fs(10)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Rectangle {
        x: graph.gutter
        y: graph.head + graph.place(0) - 0.5
        width: graph.width - x - 8
        height: 1
        color: Theme.line
    }

    Repeater {
        id: bands

        model: graph.count

        delegate: BandSlider {
            required property int index

            x: graph.gutter + index * graph.column
            width: graph.column
            label: graph.control?.labels[index] ?? ""
            value: graph.values[index] ?? 0
            from: graph.low
            to: graph.high
            focused: graph.focusIndex === index
            onPicked: next => graph.take(index, next)
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Theme.accent
            strokeWidth: 2
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: graph.points
            }
        }
    }
}
