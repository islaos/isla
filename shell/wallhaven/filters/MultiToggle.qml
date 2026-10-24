pragma ComponentBehavior: Bound

// A segmented control where any number of values are on at once: the Wallhaven filters' categories and ratings.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui.motion

// Segmented's look (HANDOFF "Segmented": padding 4, radius 18, items 28
// high, padding 0 12, radius 14, 12 px; track `fill`, an item that is on
// raised on `overlay` in bold `ink`, the others `inkDim` with `fillHover`
// faded in on a real hover). `options` is [[value, label], ...], `on`
// maps a value to whether it is on, `off` lists the values that cannot be
// chosen now (faded to 0.34, no pointer). `focusIndex` rings one item for
// the hub keys (-1 none); `toggled(value)` asks the owner to flip it.
Rectangle {
    id: toggles

    property var options: []
    property var on: ({})
    property var off: []
    property string label
    property int focusIndex: -1

    signal toggled(string value)

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 36
    radius: 18
    color: Theme.fill

    Accessible.role: Accessible.Grouping
    Accessible.name: label

    Row {
        id: row

        x: 4
        y: 4

        Repeater {
            model: toggles.options

            delegate: Item {
                id: option

                required property var modelData
                required property int index
                readonly property bool lit: toggles.on[modelData[0]] === true
                readonly property bool usable: !toggles.off.includes(modelData[0])

                // Sized for the bold label, so a flip never moves the others.
                width: Math.ceil(bold.advanceWidth) + 24
                height: 28
                opacity: usable ? 1 : 0.34

                Accessible.role: Accessible.CheckBox
                Accessible.name: option.modelData[1]
                Accessible.checkable: true
                Accessible.checked: option.lit
                Accessible.onPressAction: if (option.usable)
                    toggles.toggled(option.modelData[0])

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 1
                    anchors.bottomMargin: -1
                    radius: 14
                    visible: option.lit && !Theme.dark
                    color: Theme.shadow
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    visible: option.lit
                    color: Theme.overlay
                }
                HoverFill {
                    radius: 14
                    color: Theme.fillHover
                    under: Theme.fill
                    on: !option.lit && mouse.hot
                }

                Text {
                    anchors.centerIn: parent
                    text: option.modelData[1]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: option.lit ? Font.Bold : Font.Normal
                    color: option.lit ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }

                TextMetrics {
                    id: bold

                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Bold
                    text: option.modelData[1]
                }

                Ring {
                    shown: toggles.focusIndex === option.index
                    cornerRadius: 14
                }

                MotionArea {
                    id: mouse

                    anchors.fill: parent
                    enabled: option.usable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: toggles.toggled(option.modelData[0])
                }
            }
        }
    }
}
