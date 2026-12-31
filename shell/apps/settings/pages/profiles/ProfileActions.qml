// An opened profile's two rows: save the current values over it, or delete it.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state

Column {
    id: actions

    property string stop

    signal saveOver
    signal remove

    InfoRow {
        title: qsTrId("settings.profilesPage.saveOverIt")

        PillButton {
            small: true
            text: qsTrId("settings.profilesPage.saveOver")
            focused: actions.stop === "over"
            onClicked: actions.saveOver()
        }
    }

    InfoRow {
        title: qsTrId("settings.profilesPage.deleteProfile")

        PillButton {
            small: true
            glyph: Theme.glyph.trashCanOutline
            text: qsTrId("settings.profilesPage.delete")
            focused: actions.stop === "delete"
            onClicked: actions.remove()
        }
    }
}
