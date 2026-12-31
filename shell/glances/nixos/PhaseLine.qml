// The switch's phase in dim text, "building 41 of 63", the done count tabular in a box as wide as the expected count.
import QtQuick
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import "words.js" as Words

// HANDOFF "Live text": the count changes in place, so it sits in a box of
// as many digit widths as the expected count has digits; "of 63" is
// tabular too. Only the phase changing moves anything beside it.
Row {
    id: phase

    property real size: 14
    // Sentence case, for the card ("Building 41 of 63").
    property bool sentence: false
    readonly property bool counted: Words.counted(NixSwitch)

    spacing: Math.round(space.advanceWidth)

    Label {
        size: phase.size
        color: Theme.inkDim
        text: phase.sentence ? Words.verb(NixSwitch).replace(/^./, c => c.toUpperCase()) : Words.verb(NixSwitch)
    }
    Label {
        id: count

        size: phase.size
        tnum: true
        color: Theme.inkDim
        visible: phase.counted
        width: Math.ceil(digit.advanceWidth * String(NixSwitch.expected).length)
        horizontalAlignment: Text.AlignRight
        text: NixSwitch.done
    }
    Label {
        size: phase.size
        tnum: true
        color: Theme.inkDim
        visible: phase.counted
        text: qsTrId("glances.phaseLine.of").arg(NixSwitch.expected)
    }

    TextMetrics {
        id: digit

        font: count.font
        text: "0"
    }
    TextMetrics {
        id: space

        font: count.font
        text: " "
    }
}
