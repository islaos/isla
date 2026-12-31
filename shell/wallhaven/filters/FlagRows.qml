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
        title: qsTrId("wallhaven.flagRows.categories")
        sub: qsTrId("wallhaven.flagRows.atLeastOne")

        MultiToggle {
            label: qsTrId("wallhaven.flagRows.categories")
            options: [["general", qsTrId("wallhaven.flagRows.general")], ["anime", qsTrId("wallhaven.flagRows.anime")], ["people", qsTrId("wallhaven.flagRows.people")]]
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
        title: qsTrId("wallhaven.flagRows.rating")
        sub: Wallhaven.keyed ? qsTrId("wallhaven.flagRows.nsfwComesWithYourApi") : qsTrId("wallhaven.flagRows.nsfwNeedsAnApiKey")

        MultiToggle {
            label: qsTrId("wallhaven.flagRows.rating")
            options: [["sfw", qsTrId("wallhaven.flagRows.safe")], ["sketchy", qsTrId("wallhaven.flagRows.sketchy")], ["nsfw", qsTrId("wallhaven.flagRows.nsfw")]]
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
