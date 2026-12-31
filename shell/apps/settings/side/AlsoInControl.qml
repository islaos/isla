// The page header's link to the same page in the Control center, for the sections that share one.
import QtQuick
import qs.control.parts
import qs.services.state

// The Storybook's AlsoInControl (a secondary small button with the tune
// glyph). Hidden for a section with no Control center page.
PillButton {
    id: link

    property var section: null

    signal opened(string page)

    visible: (section?.control ?? "") !== ""
    small: true
    glyph: Theme.glyph.tune
    text: qsTrId("settings.alsoInControl.controlCenter")
    keys: ["Super", "C"] // i18n: not text
    onClicked: link.opened(section.control)
}
