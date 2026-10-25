// The Settings app's Island settings: the island's own settings (IslandSettingsBody); Edit closes the app into the pill's edit mode.
import QtQuick
import qs.control
import qs.services.state
import qs.settings.body

// Opened at this section by Home's Island settings and the launcher's.
// Its controls take Tab (no hub sections).
ControlPage {
    id: page

    IslandSettingsBody {
        width: parent.width
        spacing: 12
        shown: page.shown
        onEditRequested: {
            SettingsApp.dismiss();
            page.view.deck.edit.enter();
        }
    }
}
