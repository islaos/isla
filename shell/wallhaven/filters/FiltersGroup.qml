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
        title: qsTr("Size")
        sub: group.f.sizeMode === "any" ? qsTr("Any size") : group.f.sizeMode === "atleast" ? qsTr("At least %1").arg(group.f.size) : qsTr("Exactly %1").arg(group.f.size)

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

                label: qsTr("Size")
                focused: group.focusKey === "size"
                options: [["any", qsTr("Any")], ["atleast", qsTr("At least")], ["exact", qsTr("Exactly")]]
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
        title: qsTr("Sort")

        Segmented {
            id: sort

            label: qsTr("Sort")
            focused: group.focusKey === "sort"
            options: [["toplist", qsTr("Top")], ["date_added", qsTr("Latest")], ["random", qsTr("Random")], ["relevance", qsTr("Relevance")], ["views", qsTr("Views")], ["favorites", qsTr("Favorites")], ["hot", qsTr("Hot")]]
            current: group.f.sorting
            onPicked: value => Wallhaven.change("sorting", value)
        }
    }

    ChoiceRow {
        title: qsTr("Order")
        sub: group.f.sorting === "random" ? qsTr("Random has no order") : ""

        Segmented {
            id: order

            label: qsTr("Order")
            focused: group.focusKey === "order"
            available: group.f.sorting !== "random"
            options: [["desc", qsTr("Descending")], ["asc", qsTr("Ascending")]]
            current: group.f.order
            onPicked: value => Wallhaven.change("order", value)
        }
    }
}
