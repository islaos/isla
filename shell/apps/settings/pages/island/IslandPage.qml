// The Settings app's Island settings: the Island settings card's groups (IslandSettingsBody), wider; Edit closes the app into the pill's edit mode.
import QtQuick
import qs.control
import qs.services.state
import qs.settings.body

// The card (Super+I's cog, IslaIpc) stays; this hosts the same groups, so
// there is one implementation. Its controls take Tab (no hub sections).
ControlPage {
    id: page

    IslandSettingsBody {
        width: parent.width
        spacing: 12
        shown: page.shown
        onEditRequested: {
            SettingsApp.close();
            page.view.deck.edit.enter();
        }
    }
}
