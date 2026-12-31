pragma ComponentBehavior: Bound

// The profiles' rows, wired to the page.
import QtQuick
import qs.services.games
import qs.services.profiles
import "page.js" as Words

Column {
    id: list

    required property var page

    width: parent ? parent.width : 0

    Repeater {
        model: Profiles.list.map(p => p.id)

        delegate: ProfileRow {
            required property string modelData
            readonly property var used: Words.used(modelData, GameProfiles, Games.settings.exceptions)

            profile: Profiles.find(modelData) ?? ({
                    id: modelData,
                    name: "",
                    values: {}
                })
            on: Profiles.applied === modelData
            open: list.page.openId === modelData
            applying: list.page.applying === modelData
            line: Words.line(profile, Devices.known, used.games, used.everyGame, on)
            stop: list.page.stopOf(modelData)
            onToggled: list.page.openId = open ? "" : modelData
            onApply: list.page.apply(modelData)
            onSaveOver: list.page.saveOver(modelData)
            onRemove: list.page.remove(modelData)
        }
    }
}
