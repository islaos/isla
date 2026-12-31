pragma ComponentBehavior: Bound

// The Wallhaven page's filters group: categories, rating, size, ratio, sort and order, each change searching again.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.wallhaven
import qs.settings

// Every filter Wallhaven's search takes, as Rows with their control at the
// end (ChoiceRow): categories and ratings any number of which may be on
// (one at least), NSFW only with an API key (the line says so), the size
// at least or exactly a typed one, the aspect ratios (a pick list, any
// number at once), every sort Wallhaven has (the search field's Top,
// Latest and Random among them) and the order. Keys: one stop per toggle,
// the size field, the Segmented ones, the ratio list's button and its
// ratios while open; adjust(i, dir) moves a Segmented's choice (a toggle
// lets the keys walk to its neighbour). `done` hands the keys back after
// the size field.
Group {
    id: group

    property int focusIndex: -1
    readonly property var f: Wallhaven.filters
    readonly property bool sized: f.sizeMode !== "any"
    // "cat:i", "rate:i", "sizeField", "size", "ratio:i" (0 the button),
    // "sort", "order".
    readonly property var stopKeys: {
        const ratios = [];
        for (let i = 0; i < ratio.stops; i++)
            ratios.push("ratio:" + i);
        return ["cat:0", "cat:1", "cat:2", "rate:0", "rate:1", "rate:2"].concat(sized ? ["sizeField"] : [], ["size"], ratios, ["sort", "order"]); // i18n: not text
    }
    readonly property int stops: stopKeys.length
    readonly property string focusKey: stopKeys[focusIndex] ?? ""
    readonly property var segments: ({
            size: size,
            sort: sort,
            order: order
        })

    signal done

    function activate(i) {
        const key = stopKeys[i];
        if (key.startsWith("cat:"))
            flip(["general", "anime", "people"][Number(key.slice(4))]);
        else if (key.startsWith("rate:"))
            flip(["sfw", "sketchy", "nsfw"][Number(key.slice(5))]);
        else if (key === "sizeField")
            sizeField.focusInput();
        else if (key.startsWith("ratio:"))
            ratio.activate(Number(key.slice(6)));
    }

    function adjust(i, dir) {
        const seg = segments[stopKeys[i]];
        if (!seg)
            return false;
        seg.move(dir);
        return true;
    }

    // Flips a category or rating, never the last one on in its row, and
    // NSFW only with a key.
    function flip(name) {
        const row = ["general", "anime", "people"].includes(name) ? ["general", "anime", "people"] : ["sfw", "sketchy", "nsfw"];
        if (name === "nsfw" && !Wallhaven.keyed)
            return;
        if (f[name] && row.filter(n => f[n]).length === 1)
            return;
        Wallhaven.change(name, !f[name]);
    }

    FlagRows {
        focusKey: group.focusKey
        onToggled: name => group.flip(name)
    }

    ChoiceRow {
        title: qsTrId("wallhaven.filtersGroup.size")
        sub: group.f.sizeMode === "any" ? qsTrId("wallhaven.filtersGroup.anySize") : group.f.sizeMode === "atleast" ? qsTrId("wallhaven.filtersGroup.atLeast").arg(group.f.size) : qsTrId("wallhaven.filtersGroup.exactly").arg(group.f.size)

        Row {
            spacing: 8

            SizeField {
                id: sizeField

                visible: group.sized
                value: group.f.size
                focused: group.focusKey === "sizeField"
                onAccepted: value => Wallhaven.change("sizeText", value)
                onDone: group.done()
            }
            Segmented {
                id: size

                label: qsTrId("wallhaven.filtersGroup.size")
                focused: group.focusKey === "size"
                options: [["any", qsTrId("wallhaven.filtersGroup.any")], ["atleast", qsTrId("wallhaven.filtersGroup.atLeast2")], ["exact", qsTrId("wallhaven.filtersGroup.exactly2")]]
                current: group.f.sizeMode
                onPicked: value => Wallhaven.change("sizeMode", value)
            }
        }
    }

    RatioPick {
        id: ratio

        focusIndex: group.focusKey.startsWith("ratio:") ? Number(group.focusKey.slice(6)) : -1
    }

    ChoiceRow {
        title: qsTrId("wallhaven.filtersGroup.sort")

        Segmented {
            id: sort

            label: qsTrId("wallhaven.filtersGroup.sort")
            focused: group.focusKey === "sort"
            options: [["toplist", qsTrId("wallhaven.filtersGroup.top")], ["date_added", qsTrId("wallhaven.filtersGroup.latest")], ["random", qsTrId("wallhaven.filtersGroup.random")], ["relevance", qsTrId("wallhaven.filtersGroup.relevance")], ["views", qsTrId("wallhaven.filtersGroup.views")], ["favorites", qsTrId("wallhaven.filtersGroup.favorites")], ["hot", qsTrId("wallhaven.filtersGroup.hot")]]
            current: group.f.sorting
            onPicked: value => Wallhaven.change("sorting", value)
        }
    }

    ChoiceRow {
        title: qsTrId("wallhaven.filtersGroup.order")
        sub: group.f.sorting === "random" ? qsTrId("wallhaven.filtersGroup.randomHasNoOrder") : ""

        Segmented {
            id: order

            label: qsTrId("wallhaven.filtersGroup.order")
            focused: group.focusKey === "order"
            available: group.f.sorting !== "random"
            options: [["desc", qsTrId("wallhaven.filtersGroup.descending")], ["asc", qsTrId("wallhaven.filtersGroup.ascending")]]
            current: group.f.order
            onPicked: value => Wallhaven.change("order", value)
        }
    }
}
