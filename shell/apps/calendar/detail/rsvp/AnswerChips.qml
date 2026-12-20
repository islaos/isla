pragma ComponentBehavior: Bound
// The Yes / Maybe / No chips (28 px) of the RSVP bar; the chosen one is accent, No in danger.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.kit.chip
import "../../compose/glyphs.js" as G

Row {
    id: chips

    property string response
    // A chip pressed while the answer is on its way.
    property string pending

    signal answer(string response)

    spacing: 4

    Repeater {
        model: [
            {
                "value": "accepted",
                "text": "Yes",
                "glyph": G.check
            },
            {
                "value": "tentative",
                "text": "Maybe",
                "glyph": G.help
            },
            {
                "value": "declined",
                "text": "No",
                "glyph": G.close
            }
        ]

        Chip {
            required property var modelData

            size: 28
            pad: 10
            text: modelData.text
            glyph: modelData.glyph
            on: (chips.pending || chips.response) === modelData.value
            danger: modelData.value === "declined"
            onClicked: chips.answer(modelData.value)
        }
    }
}
