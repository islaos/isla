// The form's reminder and repeat chips, side by side or one under the other when large text does not fit.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.kit.chip
import qs.apps.calendar.compose.form
import qs.services.state
import qs.ui
import "../../draft/repeat.js" as Repeat
import "../../glyphs.js" as G

FormRow {
    id: row

    required property var form
    readonly property var f: form.f

    // Side by side, or one under the other when large text does not fit.
    Grid {
        width: parent.width
        columns: reminderChip.implicitWidth + 6 + repeatChip.implicitWidth <= width ? 2 : 1
        spacing: 6

        Chip {
            id: reminderChip

            size: 30
            pad: 10
            glyph: G.bell
            tail: G.chevronDown
            text: Repeat.reminderLabel(row.f.reminder)
            onClicked: row.form.openMenu("reminder", reminderChip)
        }
        Chip {
            id: repeatChip

            size: 30
            pad: 10
            glyph: G.repeat
            tail: G.chevronDown
            text: Repeat.recurText(row.f)
            onClicked: row.form.openMenu("repeat", repeatChip)
        }
    }
}
