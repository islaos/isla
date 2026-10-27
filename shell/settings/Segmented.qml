pragma ComponentBehavior: Bound

// A segmented control: a few labelled values (each with an optional glyph) on a fill track, the chosen one raised on the overlay in bold ink.
import QtQuick
import qs.panel.hub
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Segmented": padding 4, radius 18; items 28 high, padding 0 12,
// radius 14, 12 px; track `fill`; the chosen one on `overlay` in `ink`,
// bold, with a 1 px `shadow` under it in the light theme; the others
// `inkDim`, `fillHover` faded in on a real hover (HoverFill). `options` is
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

    signal picked(var value)

    readonly property int at: options.findIndex(o => o[0] === current)

    function move(dir) {
        if (!available)
            return;
        const i = Math.max(0, Math.min(options.length - 1, at + dir));
        if (i !== at)
            picked(options[i][0]);
    }

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 36
    radius: 18
    color: Theme.fill
    opacity: available ? 1 : 0.34
    activeFocusOnTab: available

    Accessible.role: Accessible.PageTabList
    Accessible.name: label + ": " + (at >= 0 ? options[at][1] : "")
    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)

    HubRing {
        shown: seg.available && (seg.activeFocus || seg.focused)
        cornerRadius: seg.radius
    }

    Row {
        id: row

        x: 4
        y: 4

        Repeater {
            model: seg.options

            delegate: Item {
                id: option

                required property var modelData
                required property int index
                readonly property bool on: index === seg.at
                readonly property string glyph: option.modelData[2] ?? ""

                // Sized for the bold label, so choosing never moves the others.
                width: Math.ceil(bold.advanceWidth) + 24 + (option.glyph !== "" ? 24 : 0)
                height: 28

                Accessible.role: Accessible.PageTab
                Accessible.name: option.modelData[1]
                Accessible.selected: option.on
                Accessible.onPressAction: seg.picked(option.modelData[0])

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 1
                    anchors.bottomMargin: -1
                    radius: 14
                    visible: option.on && !Theme.dark
                    color: Theme.shadow
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    visible: option.on
                    color: Theme.overlay
                }
                HoverFill {
                    radius: 14
                    color: Theme.fillHover
                    under: Theme.fill
                    on: !option.on && mouse.hot
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 8

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: option.glyph !== ""
                        size: 16
                        color: option.on ? Theme.accent : Theme.inkDim
                        text: option.glyph
                    }
                    Text {
                        id: text

                        anchors.verticalCenter: parent.verticalCenter
                        text: option.modelData[1]
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        font.weight: option.on ? Font.Bold : Font.Normal
                        color: option.on ? Theme.ink : Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }

                TextMetrics {
                    id: bold

                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Bold
                    text: option.modelData[1]
                }

                MotionArea {
                    id: mouse

                    anchors.fill: parent
                    enabled: seg.available
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(option.modelData[0])
                }
            }
        }
    }
}
