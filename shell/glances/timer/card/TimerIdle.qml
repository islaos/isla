pragma ComponentBehavior: Bound

// The Timer tab while idle: the chosen time large, the presets and Pomodoro, Start.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import "../../parts/format.js" as Fmt

// Mock .x-tm-idle: 46 px face, chips 1, 5, 10, 25 min and Pomodoro (the
// chosen one ringed in the accent), a full width accent Start.
Item {
    id: body

    property int minutes: Math.max(1, Math.round(TimerService.duration / 60000))

    width: parent ? parent.width : 0
    implicitHeight: Math.max(132, column.implicitHeight + 4)

    Column {
        id: column

        x: 4
        y: 2
        width: parent.width - 8
        spacing: 12

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            // Line height 1, as the mock: 6 above and the 46 px figures.
            topPadding: 6
            height: 52
            verticalAlignment: Text.AlignBottom
            size: 46
            bold: true
            tnum: true
            font.letterSpacing: -1
            text: Fmt.mmss(body.minutes * 60)
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Repeater {
                model: [1, 5, 10, 25]

                Chip {
                    id: preset

                    required property int modelData

                    text: qsTrId("glances.timerIdle.min").arg(preset.modelData)
                    chosen: body.minutes === preset.modelData
                    onClicked: body.minutes = preset.modelData
                }
            }
            Chip {
                glyph: String.fromCodePoint(0xF051F)
                text: qsTrId("glances.timerIdle.pomodoro")
                onClicked: body.minutes = 25
            }
        }
        PillButton {
            width: parent.width
            size: "lg"
            accent: true
            glyph: Theme.glyph.play
            text: qsTrId("glances.timerIdle.start")
            onClicked: TimerService.start(body.minutes * 60000)
        }
    }

    component Chip: PillButton {
        property bool chosen: false

        size: "sm"

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "transparent"
            border.width: 1.5
            border.color: Theme.accent
            visible: parent.chosen
        }
    }
}
