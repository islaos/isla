pragma ComponentBehavior: Bound

// Profile apply's relay: monitor, mouse and headset glyphs rising one after another over 900 ms.
import QtQuick
import qs.services.state
import qs.ui

Row {
    id: relay

    spacing: 6

    Repeater {
        model: [Theme.glyph.monitor, Theme.glyph.mouse, Theme.glyph.headphones]

        delegate: Glyph {
            id: mark

            required property string modelData
            required property int index
            property real lift: 6

            size: 16
            color: Theme.accent
            text: modelData
            opacity: 0
            transform: Translate {
                y: mark.lift
            }

            SequentialAnimation {
                running: true

                PauseAnimation {
                    duration: mark.index * 90
                }
                ParallelAnimation {
                    NumberAnimation {
                        target: mark
                        property: "opacity"
                        to: 1
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: mark
                        property: "lift"
                        to: 0
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
                PauseAnimation {
                    duration: 520 - mark.index * 90
                }
                NumberAnimation {
                    target: mark
                    property: "opacity"
                    to: 0
                    duration: 180
                }
            }
        }
    }
}
