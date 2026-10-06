pragma ComponentBehavior: Bound

// The choice's mini timeline (mock .cl-tl, 60 tall): half-hour ticks, the hatched overlap band, both bars in their colours, the now line.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.state
import "../../calendar/widgets/fmt.js" as Fmt

// Span [min start - 15 min, max end + 15 min]. Ticks: 10.5 faint tabular
// labels centred at the bottom, 1 px grid lines (ink 0.08) down to 16 px
// above it. The band (top -3, 42 tall, radius 8) hatched in danger 0.2
// (135 deg, 3 px on 7) inside a 1 px danger 0.45 outline. Bars 16 tall at
// 2 and 22, radius 8, the nick 10.5 bold in #0b0d12 (an invite: the
// colour 18% over black, a 1.5 px outline and the text in the colour).
// Now: a 2 px ink line from -5, 46 tall, with a 6 px dot on top.
Item {
    id: tl

    property var a: null
    property var b: null
    property real now: 0

    // One object, so the start and the end never come from different
    // updates (a span of 0..1 ms against real times blows up px()).
    readonly property var span: a && b ? {
        t0: Math.min(a.start, b.start) - 900000,
        t1: Math.max(a.end, b.end) + 900000
    } : null
    readonly property real t0: span ? span.t0 : 0
    readonly property real t1: span ? span.t1 : 1
    readonly property var ticks: {
        const out = [];
        if (!span)
            return out;
        for (let t = Math.ceil(span.t0 / 1800000) * 1800000; t <= span.t1 && out.length < 48; t += 1800000)
            out.push(t);
        return out;
    }

    // x of time `t`, clamped to the timeline.
    function px(t) {
        return span ? Math.max(0, Math.min(width, width * (t - t0) / (t1 - t0))) : 0;
    }

    implicitHeight: 60

    Repeater {
        model: tl.ticks

        delegate: Item {
            id: tick

            required property real modelData

            x: tl.px(modelData)
            height: tl.height

            Rectangle {
                width: 1
                height: parent.height - 16
                color: Qt.alpha(Theme.ink, 0.08)
            }
            CalText {
                x: -width / 2
                y: parent.height - height
                size: 10.5
                tnum: true
                color: Theme.inkFaint
                text: Fmt.hm(new Date(tick.modelData))
            }
        }
    }

    Item {
        readonly property real os: tl.a && tl.b ? Math.max(tl.a.start, tl.b.start) : 0
        readonly property real oe: tl.a && tl.b ? Math.min(tl.a.end, tl.b.end) : 0

        x: tl.px(os)
        y: -3
        width: Math.max(0, tl.px(oe) - x)
        height: 42

        // 135 deg stripes, 3 px every 7 px (7 * sqrt 2 along x). Rotated
        // rectangles, not a Canvas: a Canvas here stalls the island's render.
        Item {
            id: hatch

            anchors.fill: parent
            anchors.margins: 1
            clip: true

            Repeater {
                model: Math.min(80, Math.ceil((hatch.width + 2 * hatch.height) / (7 * Math.SQRT2)) + 1)

                delegate: Rectangle {
                    required property int index

                    x: -hatch.height + index * 7 * Math.SQRT2
                    y: (hatch.height - height) / 2
                    width: 3 * Math.SQRT2
                    height: hatch.height * 1.5
                    rotation: 45
                    antialiasing: true
                    color: Qt.alpha(Theme.danger, 0.2)
                }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: 8
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Theme.danger, 0.45)
        }
    }

    Bar {
        event: tl.a
        x: tl.a ? tl.px(tl.a.start) : 0
        y: 2
        width: tl.a ? tl.px(tl.a.end) - x : 0
    }
    Bar {
        event: tl.b
        x: tl.b ? tl.px(tl.b.start) : 0
        y: 22
        width: tl.b ? tl.px(tl.b.end) - x : 0
    }

    Rectangle {
        x: Math.max(0, Math.min(tl.width, tl.px(tl.now))) - 1
        y: -5
        width: 2
        height: 46
        radius: 1
        color: Theme.ink

        Rectangle {
            x: -2
            y: -2
            width: 6
            height: 6
            radius: 3
            color: Theme.ink
        }
    }

    component Bar: Rectangle {
        id: bar

        property var event: null
        readonly property bool invite: event !== null && event.invite === true
        readonly property color tone: event ? event.color : Theme.accent

        height: 16
        radius: 8
        color: invite ? Theme.mix(Theme.sheet, tone, 0.18) : tone
        border.width: invite ? 1.5 : 0
        border.color: tone
        clip: true

        CalText {
            x: 7
            width: parent.width - 14
            anchors.verticalCenter: parent.verticalCenter
            size: 10.5
            bold: true
            elide: Text.ElideRight
            // The island's own surface reads on a calendar-coloured bar in both themes.
            color: bar.invite ? bar.tone : Theme.sheet
            text: bar.event ? Fmt.nick(bar.event.title) : ""
        }
    }
}
