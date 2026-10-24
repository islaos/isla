pragma ComponentBehavior: Bound

// The Wallhaven page's filters group: categories, rating, size, ratio, sort and order, each change searching again.
import QtQuick
import qs.appearance
import qs.control.parts
import qs.services.state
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
        return ["cat:0", "cat:1", "cat:2", "rate:0", "rate:1", "rate:2"].concat(sized ? ["sizeField"] : [], ["size"], ratios, ["sort", "order"]);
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
            flip(categories.options[Number(key.slice(4))][0]);
        else if (key.startsWith("rate:"))
            flip(ratings.options[Number(key.slice(5))][0]);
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

    ChoiceRow {
        title: "Categories"
        sub: "At least one"

        MultiToggle {
            id: categories

            label: "Categories"
            options: [["general", "General"], ["anime", "Anime"], ["people", "People"]]
            on: ({
                    general: group.f.general,
                    anime: group.f.anime,
                    people: group.f.people
                })
            focusIndex: group.focusKey.startsWith("cat:") ? Number(group.focusKey.slice(4)) : -1
            onToggled: value => group.flip(value)
        }
    }

    ChoiceRow {
        title: "Rating"
        sub: Wallhaven.keyed ? "NSFW comes with your API key" : "NSFW needs an API key, under the key button"

        MultiToggle {
            id: ratings

            label: "Rating"
            options: [["sfw", "Safe"], ["sketchy", "Sketchy"], ["nsfw", "NSFW"]]
            on: ({
                    sfw: group.f.sfw,
                    sketchy: group.f.sketchy,
                    nsfw: group.f.nsfw && Wallhaven.keyed
                })
            off: Wallhaven.keyed ? [] : ["nsfw"]
            focusIndex: group.focusKey.startsWith("rate:") ? Number(group.focusKey.slice(5)) : -1
            onToggled: value => group.flip(value)
        }
    }

    ChoiceRow {
        title: "Size"
        sub: group.f.sizeMode === "any" ? "Any size" : group.f.sizeMode === "atleast" ? "At least " + group.f.size : "Exactly " + group.f.size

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

                label: "Size"
                focused: group.focusKey === "size"
                options: [["any", "Any"], ["atleast", "At least"], ["exact", "Exactly"]]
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
        title: "Sort"

        Segmented {
            id: sort

            label: "Sort"
            focused: group.focusKey === "sort"
            options: [["toplist", "Top"], ["date_added", "Latest"], ["random", "Random"], ["relevance", "Relevance"], ["views", "Views"], ["favorites", "Favorites"], ["hot", "Hot"]]
            current: group.f.sorting
            onPicked: value => Wallhaven.change("sorting", value)
        }
    }

    ChoiceRow {
        title: "Order"
        sub: group.f.sorting === "random" ? "Random has no order" : ""

        Segmented {
            id: order

            label: "Order"
            focused: group.focusKey === "order"
            available: group.f.sorting !== "random"
            options: [["desc", "Descending"], ["asc", "Ascending"]]
            current: group.f.order
            onPicked: value => Wallhaven.change("order", value)
        }
    }
}
