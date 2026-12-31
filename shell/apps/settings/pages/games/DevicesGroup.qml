// The Games page's Devices: the profile every game applies, and the way to the Profiles page.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.profiles
import qs.services.state

// Keyboard stops (`focusAt`, -1 for none): the pick row, its choices while
// open, then the link. Not drawn while no device answers a control.
Group {
    id: group

    property int focusAt: -1
    readonly property bool any: Profiles.list.length > 0
    readonly property bool present: SettingsApp.profiles.length > 0
    readonly property int stops: !present ? 0 : (any ? pick.stops : 0) + 1

    signal profilesWanted

    function press(k) {
        if (any && k < pick.stops)
            pick.press(k);
        else
            profilesWanted();
    }

    visible: present

    Caption {
        text: qsTrId("settings.gamesPage.devices")
    }

    PickRow {
        id: pick

        visible: group.any
        title: qsTrId("settings.gamesPage.profileForEveryGame")
        options: [["", qsTrId("settings.gamesPage.none")]].concat(Profiles.list.map(p => [p.id, p.name]))
        current: GameProfiles.fallback
        focusIndex: group.focusAt
        onPicked: id => GameProfiles.setDefault(id)
    }

    Hint {
        topPadding: 8
        text: group.any ? qsTrId("settings.gamesPage.appliesWhenAGameStarts") : qsTrId("settings.gamesPage.noProfilesYet")
    }

    Link {
        text: group.any ? qsTrId("settings.gamesPage.saveAndEditProfiles") : qsTrId("settings.gamesPage.makeAProfile")
        focused: group.focusAt === (group.any ? pick.stops : 0)
        onClicked: group.profilesWanted()
    }
}
