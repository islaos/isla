pragma ComponentBehavior: Bound

// The filters' Categories and Rating rows: three toggles each, at least one on in a row, NSFW only with an API key.
import QtQuick
import qs.services.wallhaven
import qs.appearance

Column {
    id: rows

    // The group's focused stop: "cat:i" or "rate:i".
    property string focusKey: ""

    readonly property var f: Wallhaven.filters

    signal toggled(string name)

    width: parent.width

    ChoiceRow {
        title: qsTr("Categories")
        sub: qsTr("At least one")

        MultiToggle {
            label: qsTr("Categories")
            options: [["general", qsTr("General")], ["anime", qsTr("Anime")], ["people", qsTr("People")]]
            on: ({
                    general: rows.f.general,
                    anime: rows.f.anime,
                    people: rows.f.people
                })
            focusIndex: rows.focusKey.startsWith("cat:") ? Number(rows.focusKey.slice(4)) : -1
            onToggled: value => rows.toggled(value)
        }
    }

    ChoiceRow {
        title: qsTr("Rating")
        sub: Wallhaven.keyed ? qsTr("NSFW comes with your API key") : qsTr("NSFW needs an API key, under the key button")

        MultiToggle {
            label: qsTr("Rating")
            options: [["sfw", qsTr("Safe")], ["sketchy", qsTr("Sketchy")], ["nsfw", qsTr("NSFW")]]
            on: ({
                    sfw: rows.f.sfw,
                    sketchy: rows.f.sketchy,
                    nsfw: rows.f.nsfw && Wallhaven.keyed
                })
            off: Wallhaven.keyed ? [] : ["nsfw"]
            focusIndex: rows.focusKey.startsWith("rate:") ? Number(rows.focusKey.slice(5)) : -1
            onToggled: value => rows.toggled(value)
        }
    }
}
