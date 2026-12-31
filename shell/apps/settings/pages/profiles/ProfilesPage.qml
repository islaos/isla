pragma ComponentBehavior: Bound

// The Settings app's Profiles: each saved set of monitor, mouse and headset values with Apply, a new one, and the way to the games' profiles.
import QtQuick
import qs.control
import qs.control.parts
import qs.control.states
import qs.services.games
import qs.services.profiles
import qs.services.state
import "page.js" as Words

// Its words and keyboard stops: page.js.
ControlPage {
    id: page

    property string openId: ""
    property string applying: ""
    readonly property var stops: Words.stops(Profiles.list, openId, Profiles.applied, newRow.naming)
    readonly property int at: view.keys.indexIn("profiles")
    readonly property var stop: at >= 0 ? stops[at] : null

    sections: [view.keys.group("profiles", stops.length, 1, i => press(stops[i])), view.keys.group("link", 1, 1, () => view.openSettings("games"))]

    function press(s) {
        if (s.kind === "open")
            openId = openId === s.id ? "" : s.id;
        else if (s.kind === "apply")
            apply(s.id);
        else if (s.kind === "over")
            saveOver(s.id);
        else if (s.kind === "delete")
            remove(s.id);
        else if (s.kind === "new")
            newRow.start();
        else if (s.kind === "name")
            newRow.edit();
        else if (s.kind === "save")
            newRow.keep();
        else
            newRow.cancel();
    }

    function stopOf(id) {
        return stop?.id === id ? stop.kind : "";
    }

    function apply(id) {
        applying = id;
        relay.restart();
        const name = Profiles.find(id).name;
        Profiles.apply(id, skipped => view.toast(Words.applied(name, skipped)));
    }

    function saveOver(id) {
        const name = Profiles.find(id).name;
        Profiles.saveOver(id, () => view.toast(qsTrId("settings.profilesPage.savedOver").arg(name)));
    }

    function remove(id) {
        const profile = Profiles.find(id);
        const used = Words.used(profile.id, GameProfiles, Games.settings.exceptions);
        openId = "";
        view.toast(Words.deleted(profile.name, used.everyGame || used.games.length > 0), qsTrId("settings.profilesPage.undo"), Profiles.remove(id));
    }

    onShownChanged: if (shown) {
        Games.load();
        Devices.read(() => {});
    }

    Timer {
        id: relay

        interval: 900
        onTriggered: page.applying = ""
    }

    Group {
        shown: page.shown
        delay: 40

        EmptyNote {
            visible: Profiles.list.length === 0
            glyph: Theme.glyph.tune
            title: qsTrId("settings.profilesPage.noProfilesYet")
            body: qsTrId("settings.profilesPage.setThenSave")
        }

        ProfileList {
            page: page
        }

        NewProfileRow {
            id: newRow

            stop: page.stop && !page.stop.id ? page.stop.kind : ""
            onSave: name => Profiles.save(name, () => page.view.toast(qsTrId("settings.profilesPage.saved").arg(name)))
            onLeave: page.view.keys.forceActiveFocus()
        }
    }

    GamesLink {
        shown: page.shown
        focused: page.view.keys.indexIn("link") === 0
        onOpen: page.view.openSettings("games")
    }
}
