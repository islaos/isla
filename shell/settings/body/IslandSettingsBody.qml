// The Island page's groups, top to bottom: The pill, Glances, Size and motion, and the note about Appearance.
import QtQuick
import qs.services.state

// Each group reveals `delay` after `shown`, 20 to 40 ms apart. Keyboard:
// Tab walks the controls, arrows pick in a segmented control, Space flips a
// switch or chip. Edit (the glances' order) asks the host through
// editRequested.
Column {
    id: body

    property bool shown: false

    signal editRequested

    spacing: 12

    PillGroup {
        shown: body.shown
        delay: 80
    }
    GlancesGroup {
        shown: body.shown
        delay: 120
        onEditRequested: body.editRequested()
    }
    SizeGroup {
        shown: body.shown
        delay: 160
    }
    LanguageGroup {
        shown: body.shown
        delay: 180
    }
    GroupNote {
        text: qsTr("Appearance, light and dark themes moved to their own page under Look.")
    }
}
