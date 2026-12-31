// One monitor range as a row: an optional glyph, its name, a slider that travels to values that are not the user's own, and the number.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

// `value` runs `from` to `to`; `picked(value)` asks for another. The
// spring follows while the pointer drags, or for a moment after a
// key step. `present`, `focused`, adjust() and press() are a keys stop's.
Item {
    id: row

    property string glyph
    property string title
    property string spoken: title
    property string suffix
    property real value: 0
    property real from: 0
    property real to: 100
    property bool stepped: false
    // Where the slider starts, and the word shown for 0.
    property int sliderAt: 170
    property string zeroWord
    property bool present: true
    property bool focused: false
    readonly property bool dragging: slider.pressed

    signal picked(int value)

    function ask(next) {
        own.restart();
        picked(Math.round(Math.max(from, Math.min(to, next))));
    }

    function adjust(dir) {
        ask(value + dir * (stepped ? 1 : Math.max(1, Math.round((to - from) / 20))));
    }

    function press() {
    }

    readonly property real share: to > from ? (value - from) / (to - from) : 0

    width: parent ? parent.width : 0
    implicitHeight: 44
    visible: present

    Timer {
        id: own

        interval: 600
    }

    ValueSpring {
        id: travel

        target: row.share
        follow: slider.pressed || own.running
        window: row.Window.window
    }

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: row.glyph !== ""
        width: 24
        size: 18
        color: Theme.ink
        text: row.glyph
    }

    Text {
        x: row.glyph !== "" ? 48 : 12
        width: row.sliderAt - 4 - x
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: row.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Slider {
        id: slider

        x: row.sliderAt
        width: row.width - x - 68
        anchors.verticalCenter: parent.verticalCenter
        wheels: false
        steps: row.stepped ? row.to - row.from : 0
        value: travel.value
        label: row.spoken
        focused: row.focused
        onMoved: v => row.ask(row.from + v * (row.to - row.from))
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        readonly property int now: travel.follow ? row.value : Math.round(row.from + travel.value * (row.to - row.from))

        text: now === 0 && row.zeroWord !== "" ? row.zeroWord : now + row.suffix
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
